//! desk-fm: what the file manager does with files (quickshell/files). It copies, moves, renames, trashes and restores, and can
//! take each of them back. The windows are the shell's; this runs once for each job, in a group of its own, so a copy goes on
//! when the shell starts again.
//!
//!   desk-fm list DIR            what is in a folder: kind, size, time, mode and name, with a tab between and 0 at the end
//!   desk-fm copy|move|link DIR  the files whose paths come first on stdin, each with 0 at the end, and an empty one after the last
//!   desk-fm trash|delete|restore   likewise
//!   desk-fm rename              likewise, in pairs: from, to
//!   desk-fm mkdir|touch PATH | undo | redo | last | trashed | empty | about PATH... | sizes DIR
//!   desk-fm made LABEL PATH...   another program made these: Undo takes them away again
//!
//! A job tells how it goes in lines of JSON: {"at"}, {"ask"}, {"end"}. After the files, stdin takes pause, resume, cancel, and what
//! to do with a file that is there already: replace, newer (only if ours is), skip or rename, with "all" for the rest. When nobody answers any more, it skips.
//!
//! Build: rustc -O -C panic=abort -C strip=symbols -C overflow-checks=on desk-fm.rs
#![forbid(unsafe_code)]

use std::collections::VecDeque;
use std::env;
use std::ffi::{OsStr, OsString};
use std::fs::{self, File, FileTimes, Metadata};
use std::io::{self, BufRead, Error, ErrorKind, Read, Write};
use std::os::unix::ffi::{OsStrExt, OsStringExt};
use std::os::unix::fs::{MetadataExt, PermissionsExt, symlink};
use std::path::{Component, Path, PathBuf};
use std::process::{Command, exit};
use std::sync::mpsc::{Receiver, TryRecvError, channel};
use std::thread;
use std::time::{Duration, Instant};

// ---- words

fn quoted(text: &OsStr) -> String {
    let mut out = String::from("\"");
    for c in text.to_string_lossy().chars() {
        match c {
            '"' | '\\' => out.extend(['\\', c]),
            c if c < ' ' => out += &format!("\\u{:04x}", c as u32),
            c => out.push(c),
        }
    }
    out + "\""
}
/// The shell may be gone. The work isn't.
fn say(line: &str) {
    let mut out = io::stdout().lock();
    let _ = writeln!(out, "{line}").and_then(|()| out.flush());
}
fn why(e: &Error) -> String {
    match e.kind() {
        ErrorKind::PermissionDenied => "No permission".into(),
        ErrorKind::NotFound => "Not there any more".into(),
        ErrorKind::StorageFull | ErrorKind::QuotaExceeded => "No space left".into(),
        ErrorKind::ReadOnlyFilesystem => "Read-only drive".into(),
        ErrorKind::AlreadyExists => "There is one already".into(),
        ErrorKind::Interrupted => "Cancelled".into(),
        _ => { let t = e.to_string(); t.split(" (os error").next().unwrap_or("").to_owned() }
    }
}
fn home() -> PathBuf { PathBuf::from(env::var_os("HOME").unwrap_or_default()) }
fn data() -> PathBuf { env::var_os("XDG_DATA_HOME").map_or_else(|| home().join(".local/share"), PathBuf::from) }
fn state() -> PathBuf { env::var_os("XDG_STATE_HOME").map_or_else(|| home().join(".local/state"), PathBuf::from).join("desktop/files") }
fn there(path: &Path) -> bool { fs::symlink_metadata(path).is_ok() }
fn name(path: &Path) -> &OsStr { path.file_name().unwrap_or(path.as_os_str()) }

/// `name (2).ext`, the first that is free. What comes after the last dot stays the end, and .tar.gz as a whole.
fn vacant(path: &Path) -> PathBuf {
    if !there(path) { return path.to_owned(); }
    let (folder, whole) = (path.parent().unwrap_or(Path::new("/")), name(path).as_bytes().to_vec());
    let dir = fs::symlink_metadata(path).is_ok_and(|m| m.is_dir());
    let mut cut = if dir { whole.len() } else { whole.iter().rposition(|b| *b == b'.').filter(|i| *i > 0).unwrap_or(whole.len()) };
    if whole[..cut].ends_with(b".tar") && cut > 4 { cut -= 4; }
    let (mut base, end) = (whole[..cut].to_vec(), &whole[cut..]);
    // From "a (2)" it goes on to "a (3)".
    let mut n = 2u32;
    if let Some(i) = base.iter().rposition(|b| *b == b'(').filter(|i| *i > 1 && base[i - 1] == b' ' && base.ends_with(b")")) {
        if let Some(k) = std::str::from_utf8(&base[i + 1..base.len() - 1]).ok().and_then(|t| t.parse::<u32>().ok()) { n = k.saturating_add(1); base.truncate(i - 1); }
    }
    loop {
        let mut next = base.clone();
        next.extend(format!(" ({n})").bytes());
        next.extend(end);
        let to = folder.join(OsStr::from_bytes(&next));
        if !there(&to) { return to; }
        n += 1;
    }
}

// ---- the trash: https://specifications.freedesktop.org/trash-spec/latest

fn coded(path: &Path) -> String {
    path.as_os_str().as_bytes().iter().map(|b| if b.is_ascii_alphanumeric() || b"-_.~/".contains(b) { (*b as char).to_string() } else { format!("%{b:02X}") }).collect()
}
fn plain(text: &str) -> PathBuf {
    let (bytes, mut out, mut i) = (text.as_bytes(), Vec::new(), 0);
    while i < bytes.len() {
        let code = (bytes[i] == b'%').then(|| text.get(i + 1..i + 3).and_then(|h| u8::from_str_radix(h, 16).ok())).flatten();
        out.push(code.unwrap_or(bytes[i]));
        i += if code.is_some() { 3 } else { 1 };
    }
    PathBuf::from(OsString::from_vec(out))
}
fn now() -> String { Command::new("date").arg("+%Y-%m-%dT%H:%M:%S").output().ok().map(|o| String::from_utf8_lossy(&o.stdout).trim().to_owned()).unwrap_or_default() }
fn me() -> u32 { fs::metadata("/proc/self").map_or(0, |m| m.uid()) }
/// Where the drive of a file begins
fn top(path: &Path) -> PathBuf {
    let dev = |p: &Path| fs::metadata(p).map(|m| m.dev()).ok();
    let mut at = path.parent().unwrap_or(path).to_owned();
    let here = dev(&at);
    while let Some(up) = at.parent() { if dev(up) != here { break; } at = up.to_owned(); }
    at
}
/// The trash for a file: yours, or the one of its drive. The second is where paths in it start from.
fn bin_for(path: &Path) -> io::Result<(PathBuf, Option<PathBuf>)> {
    let own = data().join("Trash");
    fs::create_dir_all(own.join("files"))?;
    fs::create_dir_all(own.join("info"))?;
    let here = fs::symlink_metadata(path)?.dev();
    if fs::metadata(&own)?.dev() == here { return Ok((own, None)); }
    let root = top(path);
    // A shared one counts only when others can't tamper with it.
    let shared = root.join(".Trash");
    let safe = fs::symlink_metadata(&shared).is_ok_and(|m| m.is_dir() && m.mode() & 0o1000 != 0);
    let bin = if safe { shared.join(me().to_string()) } else { root.join(format!(".Trash-{}", me())) };
    for part in ["files", "info"] {
        fs::create_dir_all(bin.join(part))?;
    }
    let _ = fs::set_permissions(&bin, fs::Permissions::from_mode(0o700));
    if fs::symlink_metadata(&bin)?.file_type().is_symlink() { return Err(Error::other("The trash of this drive is a link")); }
    Ok((bin, Some(root)))
}
fn trash(path: &Path) -> io::Result<PathBuf> {
    let own = || -> io::Result<(PathBuf, Option<PathBuf>)> { Ok((data().join("Trash"), None)) };
    let (bin, root) = bin_for(path).or_else(|e| if e.kind() == ErrorKind::PermissionDenied || e.kind() == ErrorKind::ReadOnlyFilesystem { own() } else { Err(e) })?;
    let from = root.as_deref().and_then(|r| path.strip_prefix(r).ok()).unwrap_or(path);
    // The note is made first, and its name is ours because it must not be there yet.
    let (mut to, mut n) = (bin.join("files").join(name(path)), 1);
    let note = loop {
        let mut file = name(&to).to_owned();
        file.push(".trashinfo");
        let note = bin.join("info").join(file);
        match File::options().write(true).create_new(true).open(&note) {
            Ok(mut f) if !there(&to) => { write!(f, "[Trash Info]\nPath={}\nDeletionDate={}\n", coded(from), now())?; break note; }
            Ok(_) => { fs::remove_file(&note)?; }
            Err(e) if e.kind() == ErrorKind::AlreadyExists => {}
            Err(e) => return Err(e),
        }
        n += 1;
        let mut next = name(path).to_owned();
        next.push(format!(".{n}"));
        to = bin.join("files").join(next);
    };
    let mut quiet = Job::new(channel().1);
    if let Err(e) = relocate(&mut quiet, path, &to) { let _ = fs::remove_file(&note); return Err(e); }
    Ok(to)
}
fn note_of(file: &Path) -> Option<PathBuf> {
    let bin = file.parent()?.parent()?;
    let mut n = name(file).to_owned();
    n.push(".trashinfo");
    Some(bin.join("info").join(n))
}
/// Where a file in the trash came from, and when it was thrown away
fn origin(file: &Path) -> Option<(PathBuf, String)> {
    let text = fs::read_to_string(note_of(file)?).ok()?;
    let of = |k: &str| text.lines().find_map(|l| l.strip_prefix(k)).unwrap_or("").to_owned();
    let path = plain(&of("Path="));
    let bin = file.parent()?.parent()?;
    let whole = if path.is_absolute() { path } else {
        if path.components().any(|c| c == Component::ParentDir) { return None; }
        let up = bin.parent()?;
        if name(up) == ".Trash" { up.parent()?.join(path) } else { up.join(path) }
    };
    Some((whole, of("DeletionDate=")))
}
fn bins() -> Vec<PathBuf> {
    let mut out = vec![data().join("Trash")];
    for line in fs::read_to_string("/proc/self/mounts").unwrap_or_default().lines() {
        let Some(at) = line.split(' ').nth(1) else { continue };
        let at = PathBuf::from(at.replace("\\040", " ").replace("\\011", "\t").replace("\\134", "\\"));
        if !["/media", "/run/media", "/mnt"].iter().any(|r| at.starts_with(r)) { continue; }
        out.extend([at.join(format!(".Trash-{}", me())), at.join(".Trash").join(me().to_string())].into_iter().filter(|b| b.join("files").is_dir()));
    }
    out
}

// ---- a job: its progress, and the one who asked for it

#[derive(Clone, Copy, PartialEq)]
enum Way { Replace, Newer, Skip, Rename }

struct Job {
    words: Receiver<String>,
    early: VecDeque<String>, // answers that came before the question
    alone: bool,            // nobody answers any more
    always: Option<Way>,
    bytes: u64,
    files: u64,
    all_bytes: u64,
    all_files: u64,
    now: OsString,
    told: Instant,
    made: Vec<PathBuf>,
    failed: Vec<(OsString, String)>,
    done: Vec<Op>,          // for Undo
    stopped: bool,
    fat: bool,              // the drive it goes to doesn't know every name, and no links
}
#[derive(Clone, Debug, PartialEq)]
enum Op { Move(PathBuf, PathBuf), Make(PathBuf), Trash(PathBuf, PathBuf) }

impl Job {
    fn new(words: Receiver<String>) -> Self {
        Job { words, early: VecDeque::new(), alone: false, always: None, bytes: 0, files: 0, all_bytes: 0, all_files: 0, now: OsString::new(), told: Instant::now(), made: vec![], failed: vec![], done: vec![], stopped: false, fat: false }
    }
    fn tell(&mut self, really: bool) {
        if !really && self.told.elapsed() < Duration::from_millis(120) { return; }
        self.told = Instant::now();
        say(&format!(r#"{{"at":{{"bytes":{},"files":{},"allBytes":{},"allFiles":{},"now":{}}}}}"#, self.bytes, self.files, self.all_bytes, self.all_files, quoted(&self.now)));
    }
    /// Between two pieces of work: stop, or wait while it is paused.
    fn check(&mut self) -> io::Result<()> {
        loop {
            match self.words.try_recv() {
                Ok(w) if w == "cancel" => self.stopped = true,
                Ok(w) if w == "pause" => loop {
                    match self.words.recv() { Ok(w) if w == "resume" => break, Ok(w) if w == "cancel" => { self.stopped = true; break; } Ok(_) => {} Err(_) => { self.alone = true; break; } }
                },
                Ok(w) => self.early.push_back(w),
                Err(TryRecvError::Empty) => break,
                Err(TryRecvError::Disconnected) => { self.alone = true; break; }
            }
        }
        if self.stopped { Err(Error::from(ErrorKind::Interrupted)) } else { Ok(()) }
    }
    /// What to do with one that is there already
    fn ask(&mut self, from: &Path, to: &Path) -> io::Result<Way> {
        if let Some(w) = self.always { return Ok(newer(w, from, to)); }
        if self.alone && self.early.is_empty() { return Ok(Way::Skip); }
        let fact = |p: &Path| fs::symlink_metadata(p).map_or((0, 0, false), |m| (m.len(), m.mtime(), m.is_dir()));
        let (a, b) = (fact(from), fact(to));
        say(&format!(r#"{{"ask":{{"name":{},"from":{},"to":{},"size":{},"time":{},"thereSize":{},"thereTime":{},"dir":{},"same":{}}}}}"#, quoted(name(to)), quoted(from.as_os_str()), quoted(to.as_os_str()), a.0, a.1, b.0, b.1, a.2 && b.2, !a.2 && !b.2 && a.0 == b.0 && alike(from, to, a.0)));
        loop {
            let Some(w) = self.early.pop_front().or_else(|| self.words.recv().ok()) else { self.alone = true; return Ok(Way::Skip) };
            let (word, all) = w.split_once(' ').map_or((w.as_str(), false), |(w, a)| (w, a == "all"));
            let way = match word { "replace" => Way::Replace, "newer" => Way::Newer, "skip" => Way::Skip, "rename" => Way::Rename, "cancel" => { self.stopped = true; return Err(Error::from(ErrorKind::Interrupted)); } _ => continue };
            if all { self.always = Some(way); }
            return Ok(newer(way, from, to));
        }
    }
    fn fail(&mut self, path: &Path, e: &Error) { if !self.stopped { self.failed.push((name(path).to_owned(), why(e))); } }

    /// How much there is to do
    fn count(&mut self, path: &Path) {
        let Ok(m) = fs::symlink_metadata(path) else { return };
        self.all_files += 1;
        if m.is_dir() { for f in children(path) { self.count(&f); } } else if m.is_file() { self.all_bytes += m.len(); }
    }
    fn end(&mut self, label: &str) -> ! {
        let kept = !self.done.is_empty() && write_down("undo", label, &self.done).is_ok();
        if kept { let _ = fs::remove_dir_all(state().join("redo")); }
        self.tell(true);
        let made: Vec<String> = self.made.iter().take(500).map(|p| quoted(p.as_os_str())).collect();
        let failed: Vec<String> = self.failed.iter().take(50).map(|(n, w)| format!(r#"{{"name":{},"why":{}}}"#, quoted(n), quoted(OsStr::new(w)))).collect();
        say(&format!(r#"{{"end":{{"stopped":{},"undo":{kept},"made":[{}],"count":{},"failed":[{}],"bad":{}}}}}"#, self.stopped, made.join(","), self.made.len(), failed.join(","), self.failed.len()));
        exit(i32::from(!self.failed.is_empty() || self.stopped))
    }
}
/// The newer one wins: that is one of the other answers, once both are known.
fn newer(way: Way, from: &Path, to: &Path) -> Way {
    let time = |p: &Path| fs::symlink_metadata(p).map(|m| (m.mtime(), m.mtime_nsec())).ok();
    match way { Way::Newer => if time(from) > time(to) { Way::Replace } else { Way::Skip }, w => w }
}
/// Whether two files of one size have the same beginning, middle and end
fn alike(a: &Path, b: &Path, size: u64) -> bool {
    use std::os::unix::fs::FileExt;
    let (Ok(a), Ok(b)) = (File::open(a), File::open(b)) else { return false };
    [0, size / 2, size.saturating_sub(65536)].iter().all(|at| {
        let (mut x, mut y) = (vec![0; 65536], vec![0; 65536]);
        matches!((a.read_at(&mut x, *at), b.read_at(&mut y, *at)), (Ok(n), Ok(m)) if n == m && x[..n] == y[..m])
    })
}
/// The kind of file system a folder is on, and whether it is a drive that can be pulled out
fn drive(folder: &Path) -> (String, bool) {
    let real = fs::canonicalize(folder).unwrap_or_else(|_| folder.to_owned());
    let mut best = (0, String::new(), false);
    for line in fs::read_to_string("/proc/self/mounts").unwrap_or_default().lines() {
        let mut parts = line.split(' ').skip(1);
        let (Some(at), Some(kind)) = (parts.next(), parts.next()) else { continue };
        let at = PathBuf::from(at.replace("\\040", " ").replace("\\134", "\\"));
        let deep = at.components().count();
        if real.starts_with(&at) && deep >= best.0 { best = (deep, kind.to_owned(), ["/media", "/run/media", "/mnt"].iter().any(|r| at.starts_with(r))); }
    }
    (best.1, best.2)
}
/// Until everything is really on the drive
fn flush(folder: &Path) -> bool { Command::new("sync").arg("-f").arg(folder).status().is_ok_and(|s| s.success()) }
/// A name that a drive from the world of Windows can hold
fn fitting(job: &Job, at: &Path) -> PathBuf {
    if !job.fat { return at.to_owned(); }
    let safe: Vec<u8> = name(at).as_bytes().iter().map(|b| if b"\\:*?\"<>|".contains(b) || *b < 32 { b'_' } else { *b }).collect();
    let end = safe.iter().rposition(|b| !b". ".contains(b)).map_or(safe.len(), |i| i + 1);
    at.with_file_name(OsStr::from_bytes(&safe[..end]))
}

fn children(path: &Path) -> Vec<PathBuf> { fs::read_dir(path).map(|d| d.flatten().map(|e| e.path()).collect()).unwrap_or_default() }

// ---- copying

fn dress(from: &Metadata, to: &Path) {
    let _ = fs::set_permissions(to, fs::Permissions::from_mode(from.mode() & 0o7777));
    if let (Ok(f), Ok(at)) = (File::open(to), from.modified()) { let _ = f.set_times(FileTimes::new().set_modified(at)); }
}
/// One file, first under a name of its own: under the real one it is always whole.
fn copy_file(job: &mut Job, from: &Path, m: &Metadata, to: &Path) -> io::Result<()> {
    let mut hidden = OsString::from(".");
    let short = name(to).as_bytes();
    hidden.push(OsStr::from_bytes(&short[..short.len().min(200)]));
    hidden.push(format!(".part{}", std::process::id()));
    let part = to.with_file_name(hidden);
    if job.fat && m.len() > u64::from(u32::MAX) && drive(to.parent().unwrap_or(to)).0 != "exfat" { return Err(Error::other("Larger than 4 GB, which this drive can't hold")); }
    let before = job.bytes;
    let mut work = || -> io::Result<()> {
        let source = File::open(from)?;
        let mut target = File::options().write(true).create_new(true).open(&part)?;
        // The kernel moves the pieces by itself, and shares them on drives that can.
        loop {
            job.check()?;
            let n = io::copy(&mut (&source).take(8 << 20), &mut target)?;
            if n == 0 { break; }
            job.bytes += n;
            job.tell(false);
        }
        Ok(())
    };
    // A second name for it can't take the place of a file that turned up meanwhile, as renaming would. FAT has no second names.
    let done = work().and_then(|()| {
        dress(m, &part);
        match fs::hard_link(&part, to) {
            Ok(()) => fs::remove_file(&part),
            Err(e) if e.kind() == ErrorKind::AlreadyExists || there(to) => Err(Error::from(ErrorKind::AlreadyExists)),
            Err(_) => fs::rename(&part, to),
        }
    });
    if done.is_err() { let _ = fs::remove_file(&part); job.bytes = before; }
    done
}
/// A file, link or folder to exactly `to`, which isn't there, or is a folder that both go into. Says whether all of it arrived.
fn copy(job: &mut Job, from: &Path, to: &Path, leave: bool) -> io::Result<bool> {
    job.check()?;
    let m = fs::symlink_metadata(from)?;
    job.now = name(from).to_owned();
    let kind = m.file_type();
    if kind.is_symlink() { symlink(fs::read_link(from)?, to).map_err(|e| if job.fat { Error::other("This drive has no links") } else { e })?; }
    else if kind.is_file() { copy_file(job, from, &m, to)?; }
    else if kind.is_dir() {
        let fresh = !there(to);
        if fresh { fs::create_dir(to)?; }
        let mut whole = true;
        for child in children(from) {
            let at = fitting(job, &to.join(name(&child)));
            match into(job, &child, &at, leave) { Ok(all) => whole &= all, Err(e) if job.stopped => return Err(e), Err(e) => { job.fail(&child, &e); whole = false; } }
        }
        if fresh { dress(&m, to); }
        job.files += 1;
        if leave && whole { fs::remove_dir(from)?; }
        return Ok(whole);
    } else { return Err(Error::other("Not a file that can be copied")); }
    job.files += 1;
    job.tell(false);
    if leave { fs::remove_file(from)?; }
    Ok(true)
}
/// What Undo has to do about it: bring a file back to where it was, or take a copy away
fn took(from: &Path, to: PathBuf, moved: bool) -> Op { if moved { Op::Move(from.to_owned(), to) } else { Op::Make(to) } }
/// The same where something may be there already
fn into(job: &mut Job, from: &Path, to: &Path, leave: bool) -> io::Result<bool> {
    let Ok(old) = fs::symlink_metadata(to) else { return copy(job, from, to, leave) };
    if old.is_dir() && fs::symlink_metadata(from)?.is_dir() { return copy(job, from, to, leave); }
    match job.ask(from, to)? {
        Way::Skip | Way::Newer => { job.files += 1; Ok(false) }
        Way::Rename => { let to = vacant(to); let done = copy(job, from, &to, leave)?; job.done.push(took(from, to, leave && done)); Ok(done) }
        // The old one goes to the trash, so this can be taken back as well.
        Way::Replace => { let gone = trash(to)?; job.done.push(Op::Trash(to.to_owned(), gone)); let done = copy(job, from, to, leave)?; job.done.push(took(from, to.to_owned(), leave && done)); Ok(done) }
    }
}
/// What tells whether something in here has changed: each path with its size and time
fn seals(path: &Path) -> Vec<(PathBuf, u64, i64, i64)> {
    let (mut out, mut todo) = (vec![], vec![path.to_owned()]);
    while let Some(p) = todo.pop() {
        let Ok(m) = fs::symlink_metadata(&p) else { continue };
        if m.is_dir() { todo.extend(children(&p)); }
        out.push((p, if m.is_dir() { 0 } else { m.len() }, m.mtime(), m.mtime_nsec()));
    }
    out.sort();
    out
}
fn remove_all(path: &Path) -> io::Result<()> {
    let m = fs::symlink_metadata(path)?;
    if !m.is_dir() { return fs::remove_file(path); }
    // A folder without the right to write in it can still be yours to delete.
    if m.mode() & 0o700 != 0o700 { let _ = fs::set_permissions(path, fs::Permissions::from_mode(m.mode() | 0o700)); }
    for f in children(path) { remove_all(&f)?; }
    fs::remove_dir(path)
}
/// Renamed, or carried to another drive
fn relocate(job: &mut Job, from: &Path, to: &Path) -> io::Result<()> {
    match fs::rename(from, to) {
        // To another drive: first a copy, then everything is written out, and only then what was copied goes, if it is still the same.
        Err(e) if e.kind() == ErrorKind::CrossesDevices => {
            let before = seals(from);
            let failures = job.failed.len();
            let whole = copy(job, from, to, false);
            if !matches!(whole, Ok(true)) || job.failed.len() > failures {
                if job.stopped && there(to) { let _ = remove_all(to); }
                return Err(whole.err().unwrap_or_else(|| Error::other("Not all of it could be copied, so nothing was deleted")));
            }
            if !flush(to.parent().unwrap_or(to)) { return Err(Error::other("The drive didn't take it, so nothing was deleted")); }
            if seals(from) != before { return Err(Error::other("It changed meanwhile, so the original stays too")); }
            remove_all(from)
        }
        other => other,
    }
}
fn send(job: &mut Job, from: &Path, folder: &Path, leave: bool) -> io::Result<()> {
    let m = fs::symlink_metadata(from)?;
    if m.is_dir() && fs::canonicalize(folder)?.starts_with(fs::canonicalize(from)?) { return Err(Error::other("A folder can't go into itself")); }
    let mut to = fitting(job, &folder.join(name(from)));
    if from.parent().is_some_and(|p| fs::canonicalize(p).ok() == fs::canonicalize(folder).ok()) {
        if leave { return Ok(()); }
        to = vacant(&to);
    }
    if !there(&to) {
        if leave { relocate(job, from, &to)?; job.files += 1; job.done.push(Op::Move(from.to_owned(), to.clone())); }
        else {
            // What is there of a copy that was stopped is part of it, and Undo takes it away too.
            let done = copy(job, from, &to, false);
            if there(&to) { job.done.push(Op::Make(to.clone())); }
            done?;
        }
        job.made.push(to);
        return Ok(());
    }
    let both = m.is_dir() && fs::symlink_metadata(&to)?.is_dir();
    if both {
        // Two folders of one name: what is only in one is taken along, and each file that is in both is asked about.
        if job.always.is_none() && !job.alone { match job.ask(from, &to)? { Way::Skip | Way::Newer => return Ok(()), Way::Rename => { let to = vacant(&to); copy(job, from, &to, leave)?; job.done.push(if leave { Op::Move(from.to_owned(), to.clone()) } else { Op::Make(to.clone()) }); job.made.push(to); return Ok(()); } Way::Replace => {} } }
        merge(job, from, &to, leave)?;
    } else if leave && matches!(job.ask(from, &to)?, w if { if matches!(w, Way::Skip | Way::Newer) { return Ok(()); } if w == Way::Rename { to = vacant(&to); } else { let gone = trash(&to)?; job.done.push(Op::Trash(to.clone(), gone)); } true }) {
        relocate(job, from, &to)?;
        job.files += 1;
        job.done.push(Op::Move(from.to_owned(), to.clone()));
    } else { into(job, from, &to, false)?; }
    job.made.push(to);
    Ok(())
}
fn merge(job: &mut Job, from: &Path, to: &Path, leave: bool) -> io::Result<()> {
    for child in children(from) {
        job.check()?;
        let at = fitting(job, &to.join(name(&child)));
        let both = |p: &Path| fs::symlink_metadata(p).is_ok_and(|m| m.is_dir());
        let step = if !there(&at) {
            if leave { relocate(job, &child, &at).map(|()| job.done.push(Op::Move(child.clone(), at.clone()))) } else { copy(job, &child, &at, false).map(|_| job.done.push(Op::Make(at.clone()))) }
        } else if both(&child) && both(&at) { merge(job, &child, &at, leave) }
        else { into(job, &child, &at, leave).map(|_| ()) };
        if let Err(e) = step { if job.stopped { return Err(e); } job.fail(&child, &e); }
    }
    if leave { let _ = fs::remove_dir(from); }
    Ok(())
}
fn remove(job: &mut Job, path: &Path) -> io::Result<()> {
    job.check()?;
    let m = fs::symlink_metadata(path)?;
    if m.is_dir() {
        if m.mode() & 0o700 != 0o700 { let _ = fs::set_permissions(path, fs::Permissions::from_mode(m.mode() | 0o700)); }
        for f in children(path) { remove(job, &f)?; }
        fs::remove_dir(path)?;
    } else { fs::remove_file(path)?; }
    job.files += 1;
    job.now = name(path).to_owned();
    job.tell(false);
    Ok(())
}

// ---- Undo: each job is a file with what it did, the newest last

fn stack(which: &str) -> Vec<PathBuf> { let mut all = children(&state().join(which)); all.sort(); all }
fn write_down(which: &str, label: &str, ops: &[Op]) -> io::Result<()> {
    let folder = state().join(which);
    fs::create_dir_all(&folder)?;
    let all = stack(which);
    let last = all.last().and_then(|p| name(p).to_str()?.parse::<u64>().ok()).unwrap_or(0);
    let mut out = label.as_bytes().to_vec();
    out.push(0);
    for op in ops {
        let (kind, a, b) = match op { Op::Move(a, b) => ("move", a.as_path(), b.as_path()), Op::Make(a) => ("make", a.as_path(), Path::new("")), Op::Trash(a, b) => ("trash", a.as_path(), b.as_path()) };
        for part in [OsStr::new(kind), a.as_os_str(), b.as_os_str()] { out.extend(part.as_bytes()); out.push(0); }
    }
    fs::write(folder.join(format!("{:08}", last + 1)), out)?;
    for old in all.iter().rev().skip(49) { let _ = fs::remove_file(old); }
    Ok(())
}
fn read_back(file: &Path) -> Option<(String, Vec<Op>)> {
    let data = fs::read(file).ok()?;
    let mut parts = data.split(|b| *b == 0).map(|p| PathBuf::from(OsStr::from_bytes(p)));
    let label = parts.next()?.to_string_lossy().into_owned();
    let mut ops = vec![];
    while let (Some(kind), Some(a), Some(b)) = (parts.next(), parts.next(), parts.next()) {
        ops.push(match kind.to_str()? { "move" => Op::Move(a, b), "make" => Op::Make(a), "trash" => Op::Trash(a, b), _ => return None });
    }
    Some((label, ops))
}
/// Takes the last job back, and writes down how to do it again: that is Undo for the other pile.
fn turn(job: &mut Job, from: &str, to: &str) -> ! {
    let Some((file, (label, ops))) = stack(from).pop().and_then(|f| { let r = read_back(&f)?; Some((f, r)) }) else { say(r#"{"end":{"stopped":false,"undo":false,"made":[],"count":0,"failed":[],"bad":0,"nothing":true}}"#); exit(0) };
    let mut back = vec![];
    // Names that changed places: the one in the way steps aside until its own place is free.
    let leaving: Vec<PathBuf> = ops.iter().filter_map(|o| if let Op::Move(_, b) = o { Some(b.clone()) } else { None }).collect();
    let mut aside: Vec<(PathBuf, PathBuf, PathBuf)> = vec![];
    for (i, op) in ops.into_iter().rev().enumerate() {
        let step = match &op {
            Op::Move(a, b) if there(a) && leaving.contains(a) => {
                let wait = b.with_file_name(format!(".undoing{}-{i}", std::process::id()));
                fs::rename(b, &wait).map(|()| aside.push((wait, a.clone(), b.clone())))
            }
            Op::Move(a, b) => if there(a) { Err(Error::from(ErrorKind::AlreadyExists)) } else { a.parent().map_or(Ok(()), fs::create_dir_all).and_then(|()| relocate(job, b, a)).map(|()| { job.made.push(a.clone()); back.push(Op::Move(b.clone(), a.clone())); }) },
            Op::Make(a) => trash(a).map(|t| back.push(Op::Trash(a.clone(), t))),
            Op::Trash(a, t) => put_back(job, t, a).map(|()| { job.made.push(a.clone()); back.push(Op::Make(a.clone())); }),
        };
        if let Err(e) = step { let (Op::Move(p, _) | Op::Make(p) | Op::Trash(p, _)) = &op; job.fail(p, &e); }
    }
    for (wait, a, b) in aside {
        let step = if there(&a) { Err(Error::from(ErrorKind::AlreadyExists)) } else { fs::rename(&wait, &a) };
        match step { Ok(()) => { job.made.push(a.clone()); back.push(Op::Move(b, a)); } Err(e) => { let _ = fs::rename(&wait, &b); job.fail(&a, &e); } }
    }
    let _ = fs::remove_file(file);
    if !back.is_empty() { let _ = write_down(to, &label, &back); }
    job.done.clear();
    let made: Vec<String> = job.made.iter().take(500).map(|p| quoted(p.as_os_str())).collect();
    let failed: Vec<String> = job.failed.iter().take(50).map(|(n, w)| format!(r#"{{"name":{},"why":{}}}"#, quoted(n), quoted(OsStr::new(w)))).collect();
    say(&format!(r#"{{"end":{{"stopped":false,"undo":false,"label":{},"made":[{}],"count":{},"failed":[{}],"bad":{}}}}}"#, quoted(OsStr::new(&label)), made.join(","), job.made.len(), failed.join(","), job.failed.len()));
    exit(i32::from(!job.failed.is_empty()))
}
fn put_back(job: &mut Job, file: &Path, to: &Path) -> io::Result<()> {
    if there(to) { return Err(Error::from(ErrorKind::AlreadyExists)); }
    if let Some(up) = to.parent() { fs::create_dir_all(up)?; }
    relocate(job, file, to)?;
    if let Some(note) = note_of(file) { let _ = fs::remove_file(note); }
    Ok(())
}

// ---- looking

fn list(dir: &Path) -> io::Result<()> {
    let mut out = io::BufWriter::new(io::stdout().lock());
    for entry in fs::read_dir(dir)?.flatten() {
        let path = entry.path();
        let Ok(m) = entry.metadata() else { continue };
        let link = m.file_type().is_symlink();
        let real = if link { fs::metadata(&path).ok() } else { None };
        let seen = real.as_ref().unwrap_or(&m);
        let kind = if seen.is_dir() { 'd' } else if link && real.is_none() { 'l' } else { 'f' };
        // Of a folder, how many are in it
        let size = if kind == 'd' { fs::read_dir(&path).map_or(0, |d| d.count() as u64) } else { seen.len() };
        write!(out, "{}{kind}\t{size}\t{}\t{:o}\t", if link { 'l' } else { '-' }, seen.mtime(), seen.mode() & 0o7777)?;
        out.write_all(entry.file_name().as_bytes())?;
        out.write_all(&[0])?;
    }
    out.flush()
}
fn trashed() -> io::Result<()> {
    let mut out = io::BufWriter::new(io::stdout().lock());
    for bin in bins() {
        for file in children(&bin.join("files")) {
            let (Ok(m), (from, at)) = (fs::symlink_metadata(&file), origin(&file).unwrap_or_default()) else { continue };
            write!(out, "-{}\t{}\t{at}\t", if m.is_dir() { 'd' } else { 'f' }, if m.is_dir() { children(&file).len() as u64 } else { m.len() })?;
            for p in [&from, &file] { out.write_all(p.as_os_str().as_bytes())?; out.write_all(&[0])?; }
        }
    }
    out.flush()
}
/// How much is in each folder of this one, as soon as it is known: its size, a tab, its name and 0. Several are read at once, and
/// it stays on this drive.
fn sizes(dir: &Path) -> io::Result<()> {
    let dev = fs::metadata(dir)?.dev();
    let todo: VecDeque<PathBuf> = children(dir).into_iter().filter(|p| fs::symlink_metadata(p).is_ok_and(|m| m.is_dir())).collect();
    let todo = std::sync::Arc::new(std::sync::Mutex::new(todo));
    let threads = thread::available_parallelism().map_or(2, |n| n.get().clamp(1, 4));
    let all: Vec<_> = (0..threads).map(|_| { let todo = todo.clone(); thread::spawn(move || loop {
        let Some(p) = todo.lock().ok().and_then(|mut t| t.pop_front()) else { return };
        let (mut sum, mut inner) = (0u64, vec![p.clone()]);
        while let Some(d) = inner.pop() {
            for e in fs::read_dir(&d).into_iter().flatten().flatten() {
                let Ok(m) = e.metadata() else { continue };
                if m.is_dir() { if m.dev() == dev { inner.push(e.path()); } } else { sum += m.len(); }
            }
        }
        let mut out = io::stdout().lock();
        let mut line = format!("{sum}\t").into_bytes();
        line.extend(name(&p).as_bytes());
        line.push(0);
        if out.write_all(&line).and_then(|()| out.flush()).is_err() { exit(0); }
    }) }).collect();
    for t in all { let _ = t.join(); }
    Ok(())
}
/// How large they are together, with everything in them
fn about(paths: &[PathBuf]) {
    let (mut bytes, mut files, mut dirs, mut room) = (0u64, 0u64, 0u64, 0u64);
    let mut todo: VecDeque<PathBuf> = paths.iter().cloned().collect();
    let mut seen = std::collections::HashSet::new();
    let mut told = Instant::now();
    while let Some(p) = todo.pop_front() {
        let Ok(m) = fs::symlink_metadata(&p) else { continue };
        if m.nlink() > 1 && !m.is_dir() && !seen.insert((m.dev(), m.ino())) { continue; }
        room += m.blocks() * 512;
        if m.is_dir() { dirs += 1; todo.extend(children(&p)); } else { files += 1; bytes += m.len(); }
        if told.elapsed() > Duration::from_millis(150) { told = Instant::now(); say(&format!(r#"{{"bytes":{bytes},"room":{room},"files":{files},"dirs":{dirs},"done":false}}"#)); }
    }
    say(&format!(r#"{{"bytes":{bytes},"room":{room},"files":{files},"dirs":{dirs},"done":true}}"#));
}

fn main() {
    let args: Vec<OsString> = env::args_os().skip(1).collect();
    let what = args.first().and_then(|a| a.to_str()).unwrap_or("").to_owned();
    let rest: Vec<PathBuf> = args.iter().skip(1).map(PathBuf::from).collect();
    let bad = |e: Error| -> ! { eprintln!("{}", why(&e)); exit(1) };
    match (what.as_str(), rest.as_slice()) {
        ("list", [dir]) => return list(dir).unwrap_or_else(|e| bad(e)),
        ("sizes", [dir]) => return sizes(dir).unwrap_or_else(|e| bad(e)),
        ("made", [label, paths @ ..]) if !paths.is_empty() => { let ops: Vec<Op> = paths.iter().filter(|p| p.is_absolute() && there(p)).cloned().map(Op::Make).collect(); if !ops.is_empty() { write_down("undo", &label.to_string_lossy(), &ops).unwrap_or_else(|e| bad(e)); let _ = fs::remove_dir_all(state().join("redo")); } return; }
        ("trashed", []) => return trashed().unwrap_or_else(|e| bad(e)),
        ("about", paths) if !paths.is_empty() => return about(paths),
        ("last", []) => { let of = |w: &str| stack(w).pop().and_then(|f| read_back(&f)).map_or(String::new(), |r| r.0); return say(&format!(r#"{{"undo":{},"redo":{}}}"#, quoted(OsStr::new(&of("undo"))), quoted(OsStr::new(&of("redo"))))); }
        _ => {}
    }

    let wants = matches!(what.as_str(), "copy" | "move" | "link" | "trash" | "delete" | "restore" | "rename");
    let mut input = io::BufReader::new(io::stdin());
    let mut files: Vec<PathBuf> = vec![];
    while wants {
        let mut one = vec![];
        match input.read_until(0, &mut one) { Ok(n) if n > 1 => { if one.last() == Some(&0) { one.pop(); } files.push(PathBuf::from(OsString::from_vec(one))); } _ => break }
    }
    let (send_word, words) = channel();
    thread::spawn(move || for line in input.lines().map_while(Result::ok) { if send_word.send(line.trim().to_owned()).is_err() { return; } });
    let mut job = Job::new(words);
    // Whole drives and your home aren't things to move around by accident.
    files.retain(|f| { let safe = f.is_absolute() && f.parent().is_some() && *f != home() && f.components().all(|c| c != Component::ParentDir); if !safe { job.failed.push((f.clone().into(), "Not this one".into())); } safe });
    let some = |verb: &str, n: usize, first: Option<&PathBuf>| match (n, first) { (1, Some(f)) => format!("{verb} {}", name(f).to_string_lossy()), _ => format!("{verb} {n} items") };

    match (what.as_str(), rest.as_slice()) {
        ("copy" | "move" | "link", [folder]) => {
            let leave = what == "move";
            if what != "link" { for f in &files { job.count(f); } }
            let free = Command::new("stat").args(["-f", "-c", "%a %S"]).arg(folder).output().ok().and_then(|o| { let t = String::from_utf8_lossy(&o.stdout).into_owned(); let (a, b) = t.trim().split_once(' ')?; Some(a.parse::<u64>().ok()? * b.parse::<u64>().ok()?) });
            let far = files.iter().any(|f| fs::symlink_metadata(f).map(|m| m.dev()).ok() != fs::metadata(folder).map(|m| m.dev()).ok());
            if (what == "copy" || leave && far) && free.is_some_and(|f| f < job.all_bytes) { job.failed.push((folder.clone().into(), format!("Not enough space, {} MB more needed", (job.all_bytes - free.unwrap_or(0)) / 1_000_000 + 1))); job.end(""); }
            let (kind, loose) = drive(folder);
            job.fat = ["vfat", "msdos", "exfat", "ntfs", "ntfs3", "fuseblk"].contains(&kind.as_str());
            job.tell(true);
            for f in &files {
                let step = if what == "link" { let to = vacant(&folder.join(name(f))); symlink(f, &to).map(|()| { job.done.push(Op::Make(to.clone())); job.made.push(to); }) } else { send(&mut job, f, folder, leave) };
                if let Err(e) = step { if job.stopped { break; } job.fail(f, &e); }
            }
            // Whoever pulls a stick out when this says it is done should have all of it.
            if loose && !job.made.is_empty() { say(r#"{"flush":true}"#); flush(folder); }
            job.end(&some(if leave { "Move" } else if what == "link" { "Link" } else { "Copy" }, files.len(), files.first()))
        }
        ("trash", []) => {
            job.all_files = files.len() as u64;
            for f in &files { if job.check().is_err() { break; } match trash(f) { Ok(t) => { job.done.push(Op::Trash(f.clone(), t)); job.files += 1; } Err(e) => job.fail(f, &e) } }
            job.end(&some("Delete", files.len(), files.first()))
        }
        ("delete", []) => {
            for f in &files { job.count(f); }
            for f in &files { if let Err(e) = remove(&mut job, f) { if job.stopped { break; } job.fail(f, &e); } else if let Some(n) = note_of(f).filter(|_| origin(f).is_some()) { let _ = fs::remove_file(n); } }
            job.end("")
        }
        ("empty", []) => {
            let all: Vec<PathBuf> = bins().iter().flat_map(|b| children(&b.join("files"))).collect();
            for f in &all { job.count(f); }
            for f in &all { if let Err(e) = remove(&mut job, f) { if job.stopped { break; } job.fail(f, &e); } else if let Some(n) = note_of(f) { let _ = fs::remove_file(n); } }
            job.end("")
        }
        ("restore", []) => {
            for f in &files {
                let step = origin(f).ok_or_else(|| Error::other("Nobody knows where it was")).and_then(|(to, _)| { let to = vacant(&to); put_back(&mut job, f, &to)?; Ok(to) });
                match step { Ok(to) => { job.done.push(Op::Make(to.clone())); job.made.push(to); } Err(e) => job.fail(f, &e) }
            }
            job.end(&some("Restore", files.len(), files.first()))
        }
        ("rename", []) => {
            let pairs: Vec<(PathBuf, PathBuf)> = files.chunks_exact(2).map(|p| (p[0].clone(), p[1].clone())).filter(|(a, b)| a != b).collect();
            // Names may change places, so those in the way step aside first.
            let mut way: Vec<(PathBuf, PathBuf, PathBuf)> = vec![];
            for (i, (a, b)) in pairs.iter().enumerate() {
                // "a" to "A" on a drive that takes them for one
                let one = fs::symlink_metadata(a).ok().zip(fs::symlink_metadata(b).ok()).is_some_and(|(x, y)| (x.dev(), x.ino()) == (y.dev(), y.ino()) && x.nlink() == 1);
                let taken = !one && there(b) && !pairs.iter().any(|(x, _)| x == b);
                if taken || pairs.iter().filter(|(_, y)| y == b).count() > 1 { job.fail(b, &Error::from(ErrorKind::AlreadyExists)); continue; }
                let aside = if there(b) { a.with_file_name(format!(".renaming{}-{i}", std::process::id())) } else { a.clone() };
                way.push((a.clone(), aside, b.clone()));
            }
            for (a, aside, _) in &way { if a != aside && let Err(e) = fs::rename(a, aside) { job.fail(a, &e); } }
            for (a, aside, b) in &way {
                let step = if there(b) { Err(Error::from(ErrorKind::AlreadyExists)) } else { fs::rename(aside, b) };
                match step { Ok(()) => { job.done.push(Op::Move(a.clone(), b.clone())); job.made.push(b.clone()); } Err(e) => { if a != aside { let _ = fs::rename(aside, a); } job.fail(a, &e); } }
            }
            job.end(&some("Rename", way.len(), pairs.first().map(|p| &p.0)))
        }
        ("mkdir" | "touch", [path]) => {
            let to = vacant(path);
            let step = if what == "mkdir" { fs::create_dir(&to) } else { File::options().write(true).create_new(true).open(&to).map(|_| ()) };
            match step { Ok(()) => { job.done.push(Op::Make(to.clone())); job.made.push(to.clone()); } Err(e) => job.fail(&to, &e) }
            job.end(&some("Create", 1, Some(&to)))
        }
        ("undo", []) => turn(&mut job, "undo", "redo"),
        ("redo", []) => turn(&mut job, "redo", "undo"),
        _ => { eprintln!("desk-fm list DIR | copy|move|link DIR | trash|delete|restore|rename | mkdir|touch PATH | undo | redo | last | trashed | empty | about PATH... | sizes DIR | made LABEL PATH..."); exit(2) }
    }
}
