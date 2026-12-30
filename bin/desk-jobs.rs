//! desk-jobs: hears how far downloads are, where Plasma would. Plasma Integration (in Chrome and Firefox) and KDE's apps report
//! to org.kde.JobViewServer. The shell runs this (quickshell/services/Fetching.qml): it reads a line of JSON for every change and
//! writes pause, resume or cancel with the number of a download. It has to run before a download starts: KDE's side doesn't
//! expect the name to turn up later.
//!
//! It also answers programs that want a file shown in its folder: https://www.freedesktop.org/wiki/Specifications/file-manager-interface/
//!
//! It speaks D-Bus itself, only as much as is needed: https://dbus.freedesktop.org/doc/dbus-specification.html
//!
//! Build: rustc -O -C panic=abort -C strip=symbols -C overflow-checks=on desk-jobs.rs
#![forbid(unsafe_code)]

use std::collections::{BTreeMap, HashMap};
use std::env;
use std::io::{self, BufRead, BufReader, Read, Write};
use std::os::linux::net::SocketAddrExt;
use std::os::unix::fs::MetadataExt;
use std::os::unix::net::{SocketAddr, UnixStream};
use std::process::exit;
use std::sync::mpsc::{RecvTimeoutError, channel};
use std::thread;
use std::time::{Duration, Instant};

const NAME: &str = "org.kde.JobViewServer";
const SERVER: &str = "/JobViewServer";
const VIEW: &str = "org.kde.JobViewV3";
const SHOWS: &str = "org.freedesktop.FileManager1";
const BUS: &str = "org.freedesktop.DBus";

// ---- reading what others send

#[derive(Clone, Debug)]
enum Value {
    Number(f64),
    Text(String),
    Truth(bool),
    Map(Vec<(String, Value)>),
    List(Vec<String>),
    Other,
}
impl Value {
    fn text(&self) -> &str {
        if let Value::Text(t) = self { t } else { "" }
    }
    fn number(&self) -> u64 {
        if let Value::Number(n) = self { *n as u64 } else { 0 }
    }
}

struct Reader<'a> {
    data: &'a [u8],
    at: usize,
    big: bool,
}
impl Reader<'_> {
    fn align(&mut self, to: usize) -> Option<()> {
        self.at = self.at.next_multiple_of(to);
        (self.at <= self.data.len()).then_some(())
    }
    fn take(&mut self, n: usize) -> Option<&[u8]> {
        let end = self.at.checked_add(n)?;
        let part = self.data.get(self.at..end)?;
        self.at = end;
        Some(part)
    }
    /// A number of 1, 2, 4 or 8 bytes, which starts at a multiple of its size
    fn bits(&mut self, size: usize) -> Option<u64> {
        self.align(size)?;
        let big = self.big;
        let bytes = self.take(size)?;
        let add = |n: u64, b: &u8| n << 8 | u64::from(*b);
        Some(if big { bytes.iter().fold(0, add) } else { bytes.iter().rev().fold(0, add) })
    }
    fn word(&mut self, small: bool) -> Option<String> {
        let n = self.bits(if small { 1 } else { 4 })? as usize;
        let text = String::from_utf8_lossy(self.take(n)?).into_owned();
        self.take(1)?;
        Some(text)
    }
    /// One value of the type at the start of `kind`, and what is left of `kind`
    fn value<'k>(&mut self, kind: &'k str, deep: u8) -> Option<(Value, &'k str)> {
        if deep > 32 {
            return None;
        }
        let rest = kind.get(1..)?;
        let value = match kind.as_bytes()[0] {
            b'y' => Value::Number(self.bits(1)? as f64),
            b'b' => Value::Truth(self.bits(4)? != 0),
            b'n' => Value::Number(f64::from(self.bits(2)? as u16 as i16)),
            b'q' => Value::Number(self.bits(2)? as f64),
            b'i' => Value::Number(f64::from(self.bits(4)? as u32 as i32)),
            b'u' | b'h' => Value::Number(self.bits(4)? as f64),
            b'x' => Value::Number(self.bits(8)? as i64 as f64),
            b't' => Value::Number(self.bits(8)? as f64),
            b'd' => Value::Number(f64::from_bits(self.bits(8)?)),
            b's' | b'o' => Value::Text(self.word(false)?),
            b'g' => Value::Text(self.word(true)?),
            b'v' => {
                let inner = self.word(true)?;
                self.value(&inner, deep + 1)?.0
            }
            b'(' | b'{' => {
                self.align(8)?;
                let mut left = rest;
                while !matches!(left.as_bytes().first()?, b')' | b'}') {
                    left = self.value(left, deep + 1)?.1;
                }
                return Some((Value::Other, &left[1..]));
            }
            b'a' => {
                let after = skip(rest)?;
                let long = self.bits(4)? as usize;
                self.align(if matches!(rest.as_bytes()[0], b'x' | b't' | b'd' | b'(' | b'{') { 8 } else { 1 })?;
                let end = self.at.checked_add(long).filter(|e| *e <= self.data.len())?;
                if rest.starts_with('s') {
                    let mut list = Vec::new();
                    while self.at < end {
                        list.push(self.word(false)?);
                    }
                    return Some((Value::List(list), after));
                }
                let mut map = Vec::new();
                if rest.starts_with("{s") {
                    while self.at < end {
                        self.align(8)?;
                        let key = self.word(false)?;
                        map.push((key, self.value(&rest[2..], deep + 1)?.0));
                    }
                }
                self.at = end;
                return Some((Value::Map(map), after));
            }
            _ => return None,
        };
        Some((value, rest))
    }
}

/// What comes after the first type in `kind`
fn skip(kind: &str) -> Option<&str> {
    let mut deep = 0;
    for (i, c) in kind.bytes().enumerate() {
        match c {
            b'(' | b'{' => deep += 1,
            b')' | b'}' => deep -= 1,
            b'a' => continue,
            _ => {}
        }
        if deep == 0 {
            return kind.get(i + 1..);
        }
    }
    None
}

#[derive(Default)]
struct Message {
    kind: u8,
    quiet: bool, // nobody waits for an answer
    serial: u32,
    path: String,
    interface: String,
    member: String,
    sender: String,
    args: Vec<Value>,
}

/// The next message, or none when the bus is gone or says something that makes no sense
fn receive(from: &mut impl Read) -> Option<Message> {
    let mut head = [0; 16];
    from.read_exact(&mut head).ok()?;
    let big = head[0] == b'B';
    let mut numbers = Reader { data: &head, at: 4, big };
    let (body, serial, fields) = (numbers.bits(4)? as usize, numbers.bits(4)? as u32, numbers.bits(4)? as usize);
    // The limits of the protocol
    if body > 1 << 27 || fields > 1 << 26 {
        return None;
    }
    let start = (16 + fields).next_multiple_of(8);
    let mut data = head.to_vec();
    data.resize(start + body, 0);
    from.read_exact(&mut data[16..]).ok()?;

    let mut message = Message { kind: head[1], quiet: head[2] & 1 != 0, serial, ..Default::default() };
    let mut signature = String::new();
    let mut reader = Reader { data: &data, at: 16, big };
    while reader.at < 16 + fields {
        reader.align(8)?;
        let code = reader.bits(1)?;
        let (value, _) = reader.value("v", 0)?;
        let text = value.text().to_owned();
        match code {
            1 => message.path = text,
            2 => message.interface = text,
            3 => message.member = text,
            7 => message.sender = text,
            8 => signature = text,
            _ => {}
        }
    }
    let mut reader = Reader { data: &data[start..], at: 0, big };
    let mut kind = signature.as_str();
    while !kind.is_empty() {
        let Some((value, rest)) = reader.value(kind, 0) else { break };
        message.args.push(value);
        kind = rest;
    }
    Some(message)
}

// ---- sending

struct Out {
    stream: UnixStream,
    serial: u32,
}

fn align(data: &mut Vec<u8>, to: usize) {
    data.resize(data.len().next_multiple_of(to), 0);
}
fn put(data: &mut Vec<u8>, text: &str) {
    align(data, 4);
    data.extend((text.len() as u32).to_le_bytes());
    data.extend(text.as_bytes());
    data.push(0);
}

impl Out {
    /// `fields` are the numbers and types of the header, `args` the type and text of what is in it
    fn send(&mut self, kind: u8, fields: &[(u8, char, &str)], answers: Option<u32>, args: &[(char, &str)], flags: Option<u32>) {
        let mut body = Vec::new();
        let mut signature: String = args.iter().map(|a| a.0).collect();
        for (_, text) in args {
            put(&mut body, text);
        }
        if let Some(n) = flags {
            align(&mut body, 4);
            body.extend(n.to_le_bytes());
            signature.push('u');
        }
        let mut list = Vec::new();
        for (code, what, text) in fields {
            align(&mut list, 8);
            list.extend([*code, 1, *what as u8, 0]);
            put(&mut list, text);
        }
        if let Some(n) = answers {
            align(&mut list, 8);
            list.extend([5, 1, b'u', 0]);
            list.extend(n.to_le_bytes());
        }
        if !signature.is_empty() {
            align(&mut list, 8);
            list.extend([8, 1, b'g', 0, signature.len() as u8]);
            list.extend(signature.as_bytes());
            list.push(0);
        }
        self.serial += 1;
        // Nobody has to answer. What the bus says to our requests isn't needed.
        let mut data = vec![b'l', kind, 1, 1];
        for n in [body.len() as u32, self.serial, list.len() as u32] {
            data.extend(n.to_le_bytes());
        }
        data.extend(list);
        align(&mut data, 8);
        data.extend(body);
        if self.stream.write_all(&data).is_err() {
            exit(1);
        }
    }
    fn bus(&mut self, member: &str, text: &str, flags: Option<u32>) {
        let args: &[(char, &str)] = if text.is_empty() { &[] } else { &[('s', text)] };
        self.send(1, &[(1, 'o', "/org/freedesktop/DBus"), (2, 's', BUS), (3, 's', member), (6, 's', BUS)], None, args, flags);
    }
    fn answer(&mut self, to: &Message, args: &[(char, &str)]) {
        if !to.quiet {
            self.send(2, &[(6, 's', &to.sender)], Some(to.serial), args, None);
        }
    }
    fn refuse(&mut self, to: &Message) {
        if !to.quiet {
            self.send(3, &[(4, 's', "org.freedesktop.DBus.Error.UnknownMethod"), (6, 's', &to.sender)], Some(to.serial), &[('s', "No such method")], None);
        }
    }
}

/// The session bus, once it has let us in
fn connect() -> io::Result<UnixStream> {
    let missing = || io::Error::other("no session bus");
    let address = env::var("DBUS_SESSION_BUS_ADDRESS").or_else(|_| env::var("XDG_RUNTIME_DIR").map(|d| format!("unix:path={d}/bus"))).map_err(|_| missing())?;
    let open = |one: &str| -> Option<UnixStream> {
        one.strip_prefix("unix:")?.split(',').filter_map(|p| p.split_once('=')).find_map(|(key, place)| match key {
            "path" => UnixStream::connect(plain(place)).ok(),
            "abstract" => UnixStream::connect_addr(&SocketAddr::from_abstract_name(plain(place)).ok()?).ok(),
            _ => None,
        })
    };
    let mut stream = address.split(';').find_map(open).ok_or_else(missing)?;
    let me: String = std::fs::metadata("/proc/self")?.uid().to_string().bytes().map(|b| format!("{b:02x}")).collect();
    stream.write_all(format!("\0AUTH EXTERNAL {me}\r\n").as_bytes())?;
    let (mut line, mut byte) = (Vec::new(), [0]);
    while !line.ends_with(b"\r\n") && line.len() < 1000 {
        stream.read_exact(&mut byte)?;
        line.push(byte[0]);
    }
    if !line.starts_with(b"OK ") {
        return Err(io::Error::other("the session bus refused"));
    }
    stream.write_all(b"BEGIN\r\n")?;
    Ok(stream)
}

/// An address without its %20 and the like
fn plain(text: &str) -> String {
    let (bytes, mut out, mut i) = (text.as_bytes(), Vec::new(), 0);
    while i < bytes.len() {
        let code = (bytes[i] == b'%').then(|| text.get(i + 1..i + 3).and_then(|h| u8::from_str_radix(h, 16).ok())).flatten();
        out.push(code.unwrap_or(bytes[i]));
        i += if code.is_some() { 3 } else { 1 };
    }
    String::from_utf8_lossy(&out).into_owned()
}

// ---- the downloads

struct Job {
    app: String,
    can: u64,
    who: String,
    facts: HashMap<String, Value>,
}
impl Job {
    fn text(&self, key: &str) -> &str {
        self.facts.get(key).map_or("", Value::text)
    }
    fn number(&self, key: &str) -> u64 {
        self.facts.get(key).map_or(0, Value::number)
    }
    /// The browsers give the whole path as the second line of the description, and its folder as an address.
    fn path(&self) -> String {
        let whole = self.text("descriptionValue2");
        if whole.starts_with('/') {
            return whole.to_owned();
        }
        self.text("destUrl").strip_prefix("file://").map_or(String::new(), |p| plain(p.split(['?', '#']).next().unwrap_or("")))
    }
}

fn quoted(text: &str) -> String {
    let mut out = String::from("\"");
    for c in text.chars() {
        match c {
            '"' | '\\' => out.extend(['\\', c]),
            c if c < ' ' => out += &format!("\\u{:04x}", c as u32),
            c => out.push(c),
        }
    }
    out + "\""
}
fn say(line: &str) {
    let mut out = io::stdout().lock();
    if writeln!(out, "{line}").and_then(|()| out.flush()).is_err() {
        exit(0);
    }
}
fn tell(jobs: &BTreeMap<u32, Job>) {
    let all: Vec<String> = jobs
        .iter()
        .map(|(n, j)| {
            let paused = matches!(j.facts.get("suspended"), Some(Value::Truth(true)));
            let speed = if paused { 0 } else { j.number("speed") };
            format!(
                r#"{{"id":{n},"app":{},"path":{},"size":{},"total":{},"speed":{speed},"paused":{paused},"can":{},"note":{}}}"#,
                quoted(&j.app), quoted(&j.path()), j.number("processedBytes"), j.number("totalBytes"), j.can, quoted(j.text("infoMessage"))
            )
        })
        .collect();
    say(&format!(r#"{{"jobs":[{}]}}"#, all.join(",")));
}

/// The bus says when a program that reported is gone.
fn watch(who: &str) -> String {
    format!("type='signal',sender='{BUS}',interface='{BUS}',member='NameOwnerChanged',arg0='{who}'")
}
fn view(n: u32) -> String {
    format!("{SERVER}/JobView_{n}")
}
fn describe(path: &str) -> String {
    let inside = if path == "/org/freedesktop/FileManager1" {
        let one = |name| format!(r#"<method name="{name}"><arg type="as" direction="in"/><arg type="s" direction="in"/></method>"#);
        format!(r#"<interface name="{SHOWS}">{}{}{}</interface>"#, one("ShowFolders"), one("ShowItems"), one("ShowItemProperties"))
    } else if path == SERVER {
        r#"<interface name="org.kde.JobViewServerV2"><method name="requestView"><arg type="s" direction="in"/><arg type="i" direction="in"/><arg type="a{sv}" direction="in"/><arg type="o" direction="out"/></method></interface>"#.to_owned()
    } else {
        format!(r#"<interface name="{VIEW}"><method name="terminate"><arg type="u" direction="in"/><arg type="s" direction="in"/><arg type="a{{sv}}" direction="in"/></method><method name="update"><arg type="a{{sv}}" direction="in"/></method><signal name="updateRequested"/><signal name="suspendRequested"/><signal name="resumeRequested"/><signal name="cancelRequested"/></interface>"#)
    };
    format!("<node>{inside}</node>")
}

enum Event {
    Said(Message),
    Ordered(String),
    Ended(i32),
}

fn main() {
    let stream = connect().unwrap_or_else(|e| {
        eprintln!("desk-jobs: {e}");
        exit(1)
    });
    let (events, inbox) = channel();
    let (from_shell, from_bus) = (events.clone(), events);
    let mut input = BufReader::new(stream.try_clone().unwrap_or_else(|_| exit(1)));
    thread::spawn(move || {
        while let Some(m) = receive(&mut input) {
            if from_bus.send(Event::Said(m)).is_err() {
                return;
            }
        }
        let _ = from_bus.send(Event::Ended(1));
    });
    thread::spawn(move || {
        for line in io::stdin().lock().lines().map_while(Result::ok) {
            if from_shell.send(Event::Ordered(line)).is_err() {
                return;
            }
        }
        // The shell has ended.
        let _ = from_shell.send(Event::Ended(0));
    });

    let mut out = Out { stream, serial: 0 };
    out.bus("Hello", "", None);
    // With a real Plasma running, it keeps the name, and this one waits for it.
    out.bus("RequestName", NAME, Some(0));
    // 2: take it from another file manager that lets go of it
    out.bus("RequestName", SHOWS, Some(2));

    let mut jobs: BTreeMap<u32, Job> = BTreeMap::new();
    let mut count = 0;
    let mut due: Option<Instant> = None; // a report comes in several pieces
    loop {
        let left = due.map_or(Duration::MAX, |d| d.saturating_duration_since(Instant::now()));
        let event = match inbox.recv_timeout(left) {
            Ok(e) => e,
            Err(RecvTimeoutError::Timeout) => {
                due = None;
                tell(&jobs);
                continue;
            }
            Err(RecvTimeoutError::Disconnected) => exit(1),
        };
        let changed = match event {
            Event::Ended(code) => exit(code),
            Event::Ordered(line) => {
                order(&line, &jobs, &mut out);
                false
            }
            Event::Said(m) if m.kind == 4 => gone(&m, &mut jobs, &mut out),
            Event::Said(m) if m.kind == 1 => called(&m, &mut jobs, &mut count, &mut out),
            Event::Said(_) => false,
        };
        if changed {
            due = due.or(Some(Instant::now() + Duration::from_millis(60)));
        }
    }
}

fn order(line: &str, jobs: &BTreeMap<u32, Job>, out: &mut Out) {
    let (what, n) = line.trim().split_once(' ').unwrap_or_default();
    let signal = match what {
        "pause" => "suspendRequested",
        "resume" => "resumeRequested",
        "cancel" => "cancelRequested",
        _ => return,
    };
    if let Some((n, job)) = n.parse().ok().and_then(|n| jobs.get_key_value(&n)) {
        out.send(4, &[(1, 'o', &view(*n)), (2, 's', VIEW), (3, 's', signal), (6, 's', &job.who)], None, &[], None);
    }
}

/// A program ended without a word.
fn gone(m: &Message, jobs: &mut BTreeMap<u32, Job>, out: &mut Out) -> bool {
    let [who, _, new] = m.args.as_slice() else { return false };
    if m.sender != BUS || m.member != "NameOwnerChanged" || !new.text().is_empty() {
        return false;
    }
    let before = jobs.len();
    jobs.retain(|_, j| j.who != who.text());
    for _ in jobs.len()..before {
        out.bus("RemoveMatch", &watch(who.text()), None);
    }
    jobs.len() != before
}

fn called(m: &Message, jobs: &mut BTreeMap<u32, Job>, count: &mut u32, out: &mut Out) -> bool {
    let n: u32 = m.path.strip_prefix("/JobViewServer/JobView_").and_then(|n| n.parse().ok()).unwrap_or(0);
    let mine = jobs.get(&n).is_some_and(|j| j.who == m.sender);
    match (m.member.as_str(), m.args.as_slice()) {
        ("Introspect", _) => out.answer(m, &[('s', &describe(&m.path))]),
        ("Ping", _) => out.answer(m, &[]),
        (what @ ("ShowFolders" | "ShowItems" | "ShowItemProperties"), [Value::List(files), ..]) if m.interface.is_empty() || m.interface == SHOWS => {
            let all: Vec<String> = files.iter().take(200).map(|f| quoted(f)).collect();
            say(&format!(r#"{{"show":"{what}","files":[{}]}}"#, all.join(",")));
            out.answer(m, &[]);
        }
        ("requestView", [app, can, Value::Map(hints)]) if m.path == SERVER => {
            *count += 1;
            let app = app.text();
            jobs.insert(*count, Job { app: app.strip_suffix(".desktop").unwrap_or(app).to_owned(), can: can.number(), who: m.sender.clone(), facts: hints.iter().cloned().collect() });
            out.bus("AddMatch", &watch(&m.sender), None);
            out.answer(m, &[('o', &view(*count))]);
            return true;
        }
        ("update", [Value::Map(facts)]) if mine => {
            if let Some(job) = jobs.get_mut(&n) {
                job.facts.extend(facts.iter().cloned());
            }
            out.answer(m, &[]);
            return true;
        }
        ("terminate", [code, words, _]) if mine => {
            if let Some(job) = jobs.remove(&n) {
                out.bus("RemoveMatch", &watch(&m.sender), None);
                say(&format!(r#"{{"end":{{"app":{},"path":{},"code":{},"words":{}}}}}"#, quoted(&job.app), quoted(&job.path()), code.number(), quoted(words.text())));
            }
            out.answer(m, &[]);
            return true;
        }
        _ => out.refuse(m),
    }
    false
}
