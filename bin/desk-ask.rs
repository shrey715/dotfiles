//! What the shell wants to know, as JSON. It only reads, except for `add` and `drop`, which put an app into
//! ~/.config/autostart and take it out again, `cursors`, which keeps pictures of them in the cache, and `end`.
//!
//!   desk-ask cursors | cursor NAME | defaults [.END] | choose ID TYPE... | startup | add ID | drop FILE | wallpapers | layouts | region
//!            | printers | about | updates | phones | load | end [force] PID:START...
//!
//! Build: rustc -O -C panic=abort -C strip=symbols -C overflow-checks=on desk-ask.rs
#![forbid(unsafe_code)]

use std::collections::{BTreeMap, HashMap, HashSet};
use std::env;
use std::fmt::Write as _;
use std::fs;
use std::io::Write as _;
use std::path::{Path, PathBuf};
use std::process::Command;

// ---- JSON, only as much as is needed

enum Json {
    Text(String),
    Number(f64),
    Bool(bool),
    List(Vec<Json>),
    Map(Vec<(&'static str, Json)>),
}
use Json::{Bool, List, Map, Number, Text};

impl Json {
    fn write(&self, out: &mut String) {
        match self {
            Text(text) => {
                out.push('"');
                for c in text.chars() {
                    match c {
                        '"' => out.push_str("\\\""),
                        '\\' => out.push_str("\\\\"),
                        '\n' => out.push_str("\\n"),
                        '\t' => out.push_str("\\t"),
                        c if (c as u32) < 0x20 => { let _ = write!(out, "\\u{:04x}", c as u32); }
                        c => out.push(c),
                    }
                }
                out.push('"');
            }
            Number(n) => { let _ = write!(out, "{n}"); }
            Bool(b) => out.push_str(if *b { "true" } else { "false" }),
            List(items) => {
                out.push('[');
                for (i, item) in items.iter().enumerate() {
                    if i > 0 { out.push(','); }
                    item.write(out);
                }
                out.push(']');
            }
            Map(items) => {
                out.push('{');
                for (i, (key, value)) in items.iter().enumerate() {
                    if i > 0 { out.push(','); }
                    let _ = write!(out, "\"{key}\":");
                    value.write(out);
                }
                out.push('}');
            }
        }
    }
}
fn text(words: impl Into<String>) -> Json { Text(words.into()) }

// ---- folders and files

struct Places { home: PathBuf, config: PathBuf, cache: PathBuf, data: Vec<PathBuf> }

fn folder(name: &str, usual: PathBuf) -> PathBuf {
    env::var_os(name).filter(|v| !v.is_empty()).map(PathBuf::from).unwrap_or(usual)
}
fn places() -> Places {
    let home = folder("HOME", PathBuf::from("/"));
    let mut data = vec![folder("XDG_DATA_HOME", home.join(".local/share"))];
    let more = env::var("XDG_DATA_DIRS").ok().filter(|v| !v.is_empty()).unwrap_or_else(|| "/usr/local/share:/usr/share".into());
    data.extend(more.split(':').filter(|p| !p.is_empty()).map(PathBuf::from));
    Places { config: folder("XDG_CONFIG_HOME", home.join(".config")), cache: folder("XDG_CACHE_HOME", home.join(".cache")), data, home }
}
/// Not everything on a disk is proper UTF-8, and that is no reason to give up on it.
fn read(path: &Path) -> String { fs::read(path).map(|b| String::from_utf8_lossy(&b).into_owned()).unwrap_or_default() }
fn list(path: &Path) -> Vec<PathBuf> {
    let mut all: Vec<PathBuf> = fs::read_dir(path).map(|d| d.flatten().map(|e| e.path()).collect()).unwrap_or_default();
    all.sort();
    all
}
fn name(path: &Path) -> String { path.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default() }
fn said(command: &[&str]) -> String {
    Command::new(command[0]).args(&command[1..]).env("LC_ALL", "C").output().map(|o| String::from_utf8_lossy(&o.stdout).trim().to_string()).unwrap_or_default()
}

// ---- cursors: the first picture in an Xcursor file, as a PNG

fn u32le(raw: &[u8], at: usize) -> Option<usize> { Some(u32::from_le_bytes(raw.get(at..at.checked_add(4)?)?.try_into().ok()?) as usize) }

fn png(width: usize, height: usize, pixels: &[u8]) -> Vec<u8> {
    let table: Vec<u32> = (0..256u32).map(|n| (0..8).fold(n, |c, _| if c & 1 == 1 { 0xEDB8_8320 ^ (c >> 1) } else { c >> 1 })).collect();
    let crc = |data: &[u8]| !data.iter().fold(!0u32, |c, b| table[((c ^ u32::from(*b)) & 0xFF) as usize] ^ (c >> 8));
    let part = |out: &mut Vec<u8>, kind: &[u8; 4], body: &[u8]| {
        out.extend((body.len() as u32).to_be_bytes());
        let mut both = kind.to_vec();
        both.extend(body);
        out.extend(&both);
        out.extend(crc(&both).to_be_bytes());
    };
    // Blue comes first in a cursor, and the see-through part is multiplied in.
    let mut rows = Vec::with_capacity((width * 4 + 1) * height);
    for line in pixels.chunks_exact(width * 4).take(height) {
        rows.push(0);
        for p in line.chunks_exact(4) {
            let a = u32::from(p[3]);
            let clear = |c: u8| if a == 0 { 0 } else { (u32::from(c) * 255 / a).min(255) as u8 };
            rows.extend([clear(p[2]), clear(p[1]), clear(p[0]), p[3]]);
        }
    }
    // Stored as it is: these pictures are small, and it needs no library.
    let mut packed = vec![0x78, 0x01];
    let blocks = rows.chunks(65_535).count();
    for (i, block) in rows.chunks(65_535).enumerate() {
        packed.push(u8::from(i + 1 == blocks));
        packed.extend((block.len() as u16).to_le_bytes());
        packed.extend((!(block.len() as u16)).to_le_bytes());
        packed.extend(block);
    }
    let (a, b) = rows.iter().fold((1u32, 0u32), |(a, b), v| { let a = (a + u32::from(*v)) % 65_521; (a, (b + a) % 65_521) });
    packed.extend((b << 16 | a).to_be_bytes());

    let mut head = Vec::new();
    head.extend((width as u32).to_be_bytes());
    head.extend((height as u32).to_be_bytes());
    head.extend([8, 6, 0, 0, 0]);
    let mut out = b"\x89PNG\r\n\x1a\n".to_vec();
    part(&mut out, b"IHDR", &head);
    part(&mut out, b"IDAT", &packed);
    part(&mut out, b"IEND", b"");
    out
}
/// The picture nearest to `want` pixels, and where its tip is.
fn cursor_picture(file: &Path, want: usize) -> Option<(Vec<u8>, usize, usize)> {
    let raw = fs::read(file).ok()?;
    if raw.get(..4)? != b"Xcur" { return None; }
    let at = (0..u32le(&raw, 12)?.min(4096))
        .filter_map(|i| Some((u32le(&raw, 16 + i * 12)?, u32le(&raw, 20 + i * 12)?, u32le(&raw, 24 + i * 12)?)))
        .filter(|(kind, ..)| *kind == 0xFFFD_0002)
        .min_by_key(|(_, size, _)| size.abs_diff(want))?.2;
    let (width, height) = (u32le(&raw, at.checked_add(16)?)?, u32le(&raw, at.checked_add(20)?)?);
    if width == 0 || height == 0 || width > 1024 || height > 1024 { return None; }
    let start = at.checked_add(36)?;
    let pixels = raw.get(start..start.checked_add(width * height * 4)?)?;
    Some((png(width, height, pixels), u32le(&raw, at + 24)?, u32le(&raw, at + 28)?))
}
fn cursors(p: &Places, only: Option<&str>) -> Json {
    let store = p.cache.join("desktop-settings");
    let _ = fs::create_dir_all(&store);
    let (mut seen, mut found) = (HashSet::new(), Vec::new());
    for folder in std::iter::once(p.home.join(".icons")).chain(p.data.iter().map(|d| d.join("icons"))) {
        for theme in list(&folder) {
            let (id, arrow) = (name(&theme), theme.join("cursors/left_ptr"));
            if seen.contains(&id) || only.is_some_and(|o| o != id) || !arrow.exists() { continue; }
            let stamp = fs::metadata(&arrow).and_then(|m| m.modified()).ok().and_then(|t| t.duration_since(std::time::UNIX_EPOCH).ok()).map_or(0, |d| d.as_secs());
            let picture = store.join(format!("{id}-{stamp}-96.png"));
            if only.is_some() || !picture.exists() {
                let Some((image, x, y)) = cursor_picture(&arrow, 96) else { continue };
                if fs::write(&picture, image).is_err() { continue; }
                if only.is_some() {
                    return Map(vec![("picture", text(format!("file://{}", picture.display()))), ("x", Number(x as f64)), ("y", Number(y as f64))]);
                }
            }
            let index = read(&theme.join("index.theme"));
            let title = index.lines().find_map(|l| l.strip_prefix("Name=")).unwrap_or(&id).trim();
            let title = title.replace(['-', '_'], " ").replace(" cursors", "").replace("Classic", "Black");
            let place = match id.as_str() { "Bibata-Modern-Ice" => 0, "Bibata-Modern-Classic" => 1, i if i.contains("Bibata") => 2, _ => 3 };
            found.push((place, title.to_lowercase(), Map(vec![("id", text(&id)), ("name", text(title)), ("picture", text(format!("file://{}", picture.display())))])));
            seen.insert(id);
        }
    }
    found.sort_by(|a, b| (a.0, &a.1).cmp(&(b.0, &b.1)));
    List(found.into_iter().map(|f| f.2).collect())
}

// ---- apps

struct App { file: PathBuf, name: String, icon: String, types: Vec<String>, hidden: bool, quiet: bool }

fn keys(content: &str) -> HashMap<&str, &str> {
    let (mut out, mut inside) = (HashMap::new(), false);
    for line in content.lines() {
        if line.starts_with('[') { inside = line == "[Desktop Entry]"; }
        else if inside { if let Some((key, value)) = line.split_once('=') { out.entry(key.trim()).or_insert(value.trim()); } }
    }
    out
}
/// Every app. A file in your home folder hides the same one of the system.
fn apps(p: &Places) -> BTreeMap<String, App> {
    fn walk(root: &Path, at: &Path, deep: u8, out: &mut BTreeMap<String, App>) {
        for file in list(at) {
            if file.is_dir() { if deep < 4 { walk(root, &file, deep + 1, out); } continue; }
            if file.extension().is_none_or(|e| e != "desktop") { continue; }
            let Ok(inner) = file.strip_prefix(root) else { continue };
            let id = inner.to_string_lossy().replace('/', "-");
            if out.contains_key(&id) { continue; }
            let content = read(&file);
            let k = keys(&content);
            let get = |key: &str| k.get(key).copied().unwrap_or_default();
            out.insert(id.clone(), App {
                name: if get("Name").is_empty() { id } else { get("Name").into() }, icon: get("Icon").into(), types: get("MimeType").split(';').map(String::from).collect(),
                hidden: get("Hidden") == "true", quiet: get("NoDisplay") == "true", file,
            });
        }
    }
    let mut out = BTreeMap::new();
    for data in &p.data { let root = data.join("applications"); walk(&root, &root, 0, &mut out); }
    out
}
/// Which app opens a type: your choice, then that of the system, then the first that says it can.
fn opens(p: &Places, apps: &BTreeMap<String, App>, kind: &str) -> String {
    let desktop = env::var("XDG_CURRENT_DESKTOP").unwrap_or_default().split(':').next().unwrap_or_default().to_lowercase();
    let mut folders = vec![p.config.clone(), PathBuf::from("/etc/xdg")];
    folders.extend(p.data.iter().map(|d| d.join("applications")));
    let look = |content: &str, part: &str| -> Option<String> {
        let mut inside = false;
        for line in content.lines() {
            if line.starts_with('[') { inside = line.trim() == part; }
            else if inside && line.split_once('=').is_some_and(|(k, _)| k.trim() == kind) {
                return line.split_once('=')?.1.split(';').map(str::trim).find(|id| apps.contains_key(*id)).map(String::from);
            }
        }
        None
    };
    for folder in &folders {
        for file in [format!("{desktop}-mimeapps.list"), "mimeapps.list".into()] {
            if let Some(id) = look(&read(&folder.join(file)), "[Default Applications]") { return id; }
        }
    }
    p.data.iter().find_map(|d| look(&read(&d.join("applications/mimeinfo.cache")), "[MIME Cache]")).unwrap_or_default()
}
const KINDS: [(&str, &[&str]); 9] = [
    ("Browser", &["x-scheme-handler/https", "x-scheme-handler/http", "text/html"]),
    ("Mail", &["x-scheme-handler/mailto"]),
    ("Folders", &["inode/directory"]),
    ("Text", &["text/plain", "text/markdown"]),
    ("Pictures", &["image/png", "image/jpeg", "image/webp", "image/gif", "image/bmp", "image/tiff", "image/avif", "image/svg+xml"]),
    ("Videos", &["video/mp4", "video/x-matroska", "video/webm", "video/quicktime", "video/x-msvideo", "video/mpeg"]),
    ("Music", &["audio/mpeg", "audio/flac", "audio/ogg", "audio/x-wav", "audio/mp4", "audio/x-vorbis+ogg", "audio/x-opus+ogg"]),
    ("PDF", &["application/pdf"]),
    ("Archives", &["application/zip", "application/x-tar", "application/x-compressed-tar", "application/x-7z-compressed", "application/vnd.rar"]),
];
/// The apps for each kind of file, or for one ending such as .zip
fn defaults(p: &Places, end: Option<&str>) -> Json {
    let all = apps(p);
    let end = end.map(|e| format!("*.{}", e.trim().trim_start_matches(['*', '.']).to_lowercase()));
    // weight:type:pattern, the heaviest first
    let own: Option<(String, String)> = end.and_then(|e| read(Path::new("/usr/share/mime/globs2")).lines().find_map(|l| {
        let mut parts = l.splitn(4, ':').skip(1);
        let (kind, glob) = (parts.next()?, parts.next()?);
        (glob == e).then(|| (e[1..].to_owned(), kind.to_owned()))
    }));
    let kinds: Vec<(&str, Vec<&str>)> = match &own {
        Some((end, kind)) => vec![(end, vec![kind])],
        None => KINDS.iter().map(|(k, t)| (*k, t.to_vec())).collect(),
    };
    List(kinds.iter().map(|(kind, types)| {
        let now = opens(p, &all, types[0]);
        let mut able: Vec<_> = all.iter().filter(|(id, a)| !a.hidden && !a.name.starts_with("ImageMagick") && (**id == now || a.types.iter().any(|t| t == types[0] || types[0].starts_with("text/") && t == "text/plain"))).collect();
        able.sort_by_key(|(id, a)| (**id != now, a.quiet, a.name.to_lowercase()));
        let mut names = HashSet::new();
        let able = able.into_iter().filter(|(_, a)| names.insert(a.name.clone())).map(|(id, a)| {
            let mine: Vec<Json> = types.iter().filter(|t| a.types.iter().any(|x| x == *t)).map(|t| text(*t)).collect();
            Map(vec![("id", text(id)), ("name", text(&a.name)), ("icon", text(&a.icon)), ("types", List(if mine.is_empty() { types.iter().map(|t| text(*t)).collect() } else { mine }))])
        }).collect();
        Map(vec![("kind", text(*kind)), ("name", text(all.get(&now).map_or("", |a| &a.name))), ("now", text(now)), ("apps", List(able))])
    }).collect())
}
/// The app you chose opens these types. For folders the others give up their claim: some programs don't ask for your choice and
/// take the first that says it can, and that was one that shows how full the disk is.
fn choose(p: &Places, id: &str, types: &[&str]) -> bool {
    let all = apps(p);
    if !all.contains_key(id) || types.is_empty() { return false; }
    if !Command::new("xdg-mime").arg("default").arg(id).args(types).status().is_ok_and(|s| s.success()) { return false; }
    if !types.contains(&"inode/directory") { return true; }
    let file = p.config.join("mimeapps.list");
    let others: String = all.iter().filter(|(i, a)| *i != id && a.types.iter().any(|t| t == "inode/directory")).map(|(i, _)| format!("{i};")).collect();
    let (mut out, mut inside, mut done) = (Vec::new(), false, false);
    let line = format!("inode/directory={others}");
    for l in read(&file).lines() {
        if l.starts_with('[') { inside = l.trim() == "[Removed Associations]"; out.push(l.to_owned()); if inside { out.push(line.clone()); done = true; } continue; }
        if inside && l.starts_with("inode/directory=") { continue; }
        out.push(l.to_owned());
    }
    if !done { out.extend([String::new(), "[Removed Associations]".into(), line]); }
    let next = file.with_extension("list.new");
    fs::write(&next, out.join("\n") + "\n").and_then(|()| fs::rename(&next, &file)).is_ok()
}
fn startup(p: &Places) -> Json {
    List(list(&p.config.join("autostart")).into_iter().filter(|f| f.extension().is_some_and(|e| e == "desktop")).map(|file| {
        let content = read(&file);
        let k = keys(&content);
        let id = file.file_stem().map(|s| s.to_string_lossy().into_owned()).unwrap_or_default();
        Map(vec![("file", text(file.to_string_lossy())), ("name", text(k.get("Name").copied().unwrap_or(&id))), ("icon", text(k.get("Icon").copied().unwrap_or_default())), ("on", Bool(k.get("Hidden") != Some(&"true"))), ("id", text(id))])
    }).collect())
}
fn wallpapers(p: &Places) -> Json {
    let now = fs::canonicalize(p.config.join("wallpaper.jpg")).unwrap_or_else(|_| p.config.join("wallpaper.jpg"));
    let folder = now.parent().filter(|_| now.is_file()).map_or_else(|| p.home.join("Pictures"), Path::to_path_buf);
    let mut all: Vec<PathBuf> = list(&folder).into_iter().filter(|f| f.extension().is_some_and(|e| ["jpg", "jpeg", "png", "webp"].contains(&e.to_string_lossy().to_lowercase().as_str()))).collect();
    all.sort_by_key(|f| name(f).to_lowercase());
    Map(vec![("now", text(now.to_string_lossy())), ("folder", text(folder.to_string_lossy())), ("all", List(all.iter().map(|f| text(f.to_string_lossy())).collect()))])
}

// ---- the computer

fn layouts() -> Json {
    let (content, mut part, mut out) = (read(Path::new("/usr/share/X11/xkb/rules/evdev.lst")), "", Vec::new());
    for line in content.lines() {
        if let Some(head) = line.strip_prefix('!') { part = head.trim(); continue; }
        let Some((code, title)) = line.trim().split_once(char::is_whitespace) else { continue };
        let title = title.trim();
        match part {
            "layout" if code != "custom" => out.push((title, code, "")),
            "variant" => if let Some((layout, title)) = title.split_once(": ") { out.push((title, layout, code)); },
            _ => {}
        }
    }
    out.sort_by_key(|l| l.0);
    List(out.into_iter().map(|(title, layout, variant)| Map(vec![("layout", text(layout)), ("variant", text(variant)), ("name", text(title))])).collect())
}
fn region() -> Json {
    let time = said(&["timedatectl", "show"]);
    let get = |key: &str| time.lines().find_map(|l| l.strip_prefix(key)?.strip_prefix('=')).unwrap_or_default().to_string();
    let status = said(&["localectl", "status"]);
    let locale = |key: &str| status.split_whitespace().find_map(|w| w.strip_prefix(key)?.strip_prefix('=')).map(String::from);
    let language = locale("LANG").unwrap_or_default();
    let lines = |all: String| List(all.lines().map(text).collect());
    let locales = said(&["locale", "-a"]).lines().filter(|l| l.to_lowercase().contains("utf8") && !l.starts_with("C.")).map(text).collect();
    Map(vec![("zone", text(get("Timezone"))), ("auto", Bool(get("NTP") == "yes")), ("zones", lines(said(&["timedatectl", "list-timezones"]))),
        ("formats", text(locale("LC_TIME").unwrap_or_else(|| language.clone()))), ("language", text(language)), ("locales", List(locales))])
}
fn printers() -> Json {
    let usual = said(&["lpstat", "-d"]);
    let usual = usual.rsplit(": ").next().unwrap_or_default();
    let mut out: Vec<(String, bool, String)> = Vec::new();
    for line in said(&["lpstat", "-p"]).lines() {
        if let Some(rest) = line.strip_prefix("printer ") { out.push((rest.split_whitespace().next().unwrap_or_default().into(), !line.contains("disabled"), String::new())); }
        else if let Some(last) = out.last_mut() { if !line.trim().is_empty() { last.2 = line.trim().into(); } }
    }
    List(out.into_iter().map(|(name, on, note)| Map(vec![("usual", Bool(name == usual)), ("name", text(name)), ("on", Bool(on)), ("note", text(note))])).collect())
}
fn about(p: &Places) -> Json {
    let line = |file: &str| read(Path::new(file)).trim().to_string();
    let release = line("/etc/os-release");
    let system = release.lines().find_map(|l| l.strip_prefix("PRETTY_NAME=")).unwrap_or_default().trim_matches('"').to_string();
    let after = |file: &str, key: &str| read(Path::new(file)).lines().find(|l| l.starts_with(key)).and_then(|l| Some(l.split_once(':')?.1.trim().to_string())).unwrap_or_default();
    let kilobytes: f64 = after("/proc/meminfo", "MemTotal").split_whitespace().next().and_then(|n| n.parse().ok()).unwrap_or(0.0);
    let cards: Vec<String> = said(&["lspci"]).lines().filter(|l| ["VGA", "3D", "Display"].iter().any(|k| l.contains(k))).filter_map(|l| Some(l.split_once(": ")?.1.split(" (rev").next()?.to_string())).collect();
    let version = |said: String| said.split_whitespace().find(|w| w.contains('.') && w.starts_with(|c: char| c.is_ascii_digit())).unwrap_or_default().trim_end_matches(',').to_string();
    let disk = said(&["df", "-B1", "--output=avail,size", "/"]);
    let disk: Vec<f64> = disk.lines().last().unwrap_or_default().split_whitespace().filter_map(|n| n.parse().ok()).collect();
    let product = line("/sys/class/dmi/id/product_name");
    let facts = [
        ("Computer", if product.is_empty() { line("/sys/class/dmi/id/board_name") } else { product }), ("System", system), ("Kernel", line("/proc/sys/kernel/osrelease")),
        ("Desktop", format!("Hyprland {}, Quickshell {}", version(said(&["hyprctl", "version"])), version(said(&["quickshell", "--version"])))),
        ("Processor", after("/proc/cpuinfo", "model name").replace("(R)", "").replace("(TM)", "")), ("Graphics", cards.join(", ")), ("Memory", format!("{:.1} GB", kilobytes / 1_048_576.0)),
        ("Disk", format!("{:.0} GB free of {:.0} GB", disk.first().unwrap_or(&0.0) / 1e9, disk.get(1).unwrap_or(&0.0) / 1e9)),
    ];
    let _ = p;
    Map(vec![("facts", List(facts.into_iter().map(|(k, v)| List(vec![text(k), text(v)])).collect()))])
}

// ---- the phone and tablet, from KDE Connect. It isn't started for this.

const BUS: &str = "org.kde.kdeconnect";
/// What busctl prints, as its values: `as 2 "a" "b"` becomes 2, a, b.
fn values(line: &str) -> Vec<String> {
    let (mut out, mut now, mut quoted, mut chars) = (Vec::new(), String::new(), false, line.chars());
    while let Some(c) = chars.next() {
        match c {
            '"' => { if quoted { out.push(std::mem::take(&mut now)); } quoted = !quoted; }
            '\\' if quoted => if let Some(next) = chars.next() { now.push(match next { 'n' => '\n', 't' => '\t', c => c }); },
            ' ' if !quoted => if !now.is_empty() { out.push(std::mem::take(&mut now)); },
            c => now.push(c),
        }
    }
    if !now.is_empty() { out.push(now); }
    if !out.is_empty() { out.remove(0); }
    out
}
fn ask(what: &str, path: &str, more: &[&str]) -> Vec<Vec<String>> {
    let mut command = vec!["busctl", "--user", "--auto-start=no", "--timeout=2", what, BUS, path];
    command.extend(more);
    said(&command).lines().map(values).collect()
}
fn phones() -> Json {
    let root = "/modules/kdeconnect";
    let ids: Vec<String> = ask("call", root, &["org.kde.kdeconnect.daemon", "devices", "bb", "false", "false"]).into_iter().next().unwrap_or_default().into_iter().skip(1).collect();
    let mut out = Vec::new();
    for id in ids.iter().filter(|id| id.chars().all(|c| c.is_ascii_alphanumeric() || c == '_')) {
        let path = format!("{root}/devices/{id}");
        let d = ask("get-property", &path, &["org.kde.kdeconnect.device", "name", "type", "isReachable", "isPaired", "isPairRequestedByPeer", "isPairRequested", "verificationKey"]);
        let get = |i: usize| d.get(i).and_then(|v| v.first()).cloned().unwrap_or_default();
        let (reachable, paired) = (get(2) == "true", get(3) == "true");
        if get(0).is_empty() || !(reachable || paired) { continue; }
        let here = reachable && paired;
        let part = |name: &str, first: &str, second: &str| -> (String, String) {
            if !here { return Default::default(); }
            let v = ask("get-property", &format!("{path}/{name}"), &[&format!("org.kde.kdeconnect.device.{name}"), first, second]);
            let get = |i: usize| v.get(i).and_then(|v| v.first()).cloned().unwrap_or_default();
            (get(0), get(1))
        };
        let (charge, charging) = part("battery", "charge", "isCharging");
        let (network, bars) = part("connectivity_report", "cellularNetworkType", "cellularNetworkStrength");
        let charge = charge.parse().ok().filter(|c| (0.0..=100.0).contains(c)).unwrap_or(-1.0);
        let can = if here { ask("call", &path, &["org.kde.kdeconnect.device", "loadedPlugins"]).into_iter().next().unwrap_or_default().into_iter().skip(1).map(|p| text(p.trim_start_matches("kdeconnect_"))).collect() } else { vec![] };
        out.push(((!here, !paired, get(1) != "phone", get(0)), Map(vec![
            ("id", text(id)), ("name", text(get(0))), ("type", text(get(1))), ("here", Bool(here)), ("paired", Bool(paired)), ("asks", Bool(get(4) == "true")), ("asked", Bool(get(5) == "true")), ("key", text(get(6))),
            ("battery", Number(charge)), ("charging", Bool(charging == "true")), ("network", text(network)), ("bars", Number(bars.parse().unwrap_or(-1.0))), ("can", List(can)),
        ])));
    }
    out.sort_by(|a, b| a.0.cmp(&b.0));
    List(out.into_iter().map(|d| d.1).collect())
}

// ---- what uses the computer. One line every two seconds, until nobody reads it.

struct One { pid: u32, parent: u32, name: String, mine: bool, ticks: u64, start: u64, memory: u64 }

fn one(pid: u32, me: u32) -> Option<One> {
    let stat = read(&PathBuf::from(format!("/proc/{pid}/stat")));
    let (head, tail) = stat.rsplit_once(')')?;
    let tail: Vec<&str> = tail.split_whitespace().collect();
    let status = read(&PathBuf::from(format!("/proc/{pid}/status")));
    let field = |key: &str| status.lines().find_map(|l| l.strip_prefix(key)?.split_whitespace().next()?.parse::<u64>().ok());
    Some(One {
        pid, name: head.split_once('(')?.1.to_string(), parent: tail.get(1)?.parse().ok()?, start: tail.get(19)?.parse().ok()?,
        ticks: tail.get(11)?.parse::<u64>().ok()? + tail.get(12)?.parse::<u64>().ok()?,
        // Its own memory. What it shares with others, such as libraries, isn't counted. The kernel's threads have none.
        memory: field("RssAnon:")? * 1024, mine: field("Uid:")? == u64::from(me),
    })
}
fn me() -> u32 { read(Path::new("/proc/self/status")).lines().find_map(|l| l.strip_prefix("Uid:")?.split_whitespace().next()?.parse().ok()).unwrap_or(u32::MAX) }
fn everyone() -> HashMap<u32, One> {
    let me = me();
    fs::read_dir("/proc").into_iter().flatten().flatten().filter_map(|e| e.file_name().to_str()?.parse().ok()).filter_map(|pid| Some((pid, one(pid, me)?))).collect()
}
/// These start the others, so what they start is an app of its own.
const STARTERS: [&str; 5] = ["systemd", "Hyprland", "quickshell", "sddm-helper", "start-hyprland"];
/// Without these there is no desktop, so they can't be ended from here.
const NEEDED: [&str; 12] = ["systemd", "(sd-pam)", "Hyprland", "quickshell", "start-hyprland", "dbus-daemon", "dbus-broker", "dbus-broker-lau", "Xwayland", "pipewire", "wireplumber", "sddm-helper"];

/// The app it belongs to: up through its parents, until something that only starts others.
fn leader(all: &HashMap<u32, One>, mut pid: u32) -> u32 {
    for _ in 0..64 {
        let Some(up) = all.get(&pid).and_then(|p| all.get(&p.parent)) else { break };
        if up.pid < 3 || STARTERS.contains(&up.name.as_str()) { break; }
        pid = up.pid;
    }
    pid
}
/// The name that systemd's unit has for it: app-flatpak-com.discordapp.Discord-123.scope
fn unit(pid: u32) -> String {
    let group = read(&PathBuf::from(format!("/proc/{pid}/cgroup")));
    let leaf = group.trim().rsplit('/').next().unwrap_or_default().replace("\\x2d", "-");
    leaf.strip_prefix("app-").and_then(|l| Some(l.trim_start_matches("flatpak-").rsplit_once('-')?.0.to_string())).unwrap_or_default()
}
/// python3 and sh say little. The script they run says more.
fn called(p: &One) -> String {
    let command = fs::read(format!("/proc/{}/cmdline", p.pid)).unwrap_or_default();
    let words: Vec<String> = command.split(|b| *b == 0).map(|w| String::from_utf8_lossy(w).into_owned()).collect();
    let last = |w: &String| w.rsplit('/').next().unwrap_or_default().to_string();
    if ["python", "bash", "sh", "node", "perl", "ruby", "zsh"].iter().any(|n| p.name.starts_with(n)) {
        // After -c comes a program, not the name of one.
        if let Some(script) = words.iter().skip(1).find(|w| !w.starts_with('-') && !w.is_empty()).filter(|_| !words.iter().take(3).any(|w| w.starts_with('-') && w.ends_with('c'))) { return last(script).chars().take(40).collect(); }
    }
    // The kernel cuts names after 15 letters.
    words.first().map(last).filter(|w| w.starts_with(&p.name) && !w.contains(' ')).unwrap_or_else(|| p.name.clone())
}
fn heat() -> (f64, f64) {
    let (mut warm, mut fan) = (0.0, 0.0);
    for chip in list(Path::new("/sys/class/hwmon")) {
        let kind = read(&chip.join("name"));
        for file in list(&chip) {
            let (n, value) = (name(&file), || read(&file).trim().parse::<f64>().unwrap_or(0.0));
            if n.starts_with("temp") && n.ends_with("_input") && ["coretemp", "k10temp", "zenpower"].contains(&kind.trim()) { warm = f64::max(warm, value() / 1000.0); }
            if n.starts_with("fan") && n.ends_with("_input") { fan = f64::max(fan, value()); }
        }
    }
    (warm, fan)
}
/// Bytes that came in, went out, were read and were written, on real devices only
fn moved() -> [f64; 4] {
    let mut sum = [0.0; 4];
    for line in read(Path::new("/proc/net/dev")).lines() {
        let Some((device, rest)) = line.split_once(':') else { continue };
        if !Path::new("/sys/class/net").join(device.trim()).join("device").exists() { continue; }
        let n: Vec<f64> = rest.split_whitespace().filter_map(|v| v.parse().ok()).collect();
        sum[0] += n.first().unwrap_or(&0.0);
        sum[1] += n.get(8).unwrap_or(&0.0);
    }
    for line in read(Path::new("/proc/diskstats")).lines() {
        let n: Vec<&str> = line.split_whitespace().collect();
        if n.len() < 10 || !Path::new("/sys/block").join(n[2]).join("device").exists() { continue; }
        sum[2] += n[5].parse::<f64>().unwrap_or(0.0) * 512.0;
        sum[3] += n[9].parse::<f64>().unwrap_or(0.0) * 512.0;
    }
    sum
}
fn load() -> ! {
    let clock = || {
        let n: Vec<u64> = read(Path::new("/proc/stat")).lines().next().unwrap_or_default().split_whitespace().skip(1).take(8).filter_map(|v| v.parse().ok()).collect();
        (n.iter().sum::<u64>(), n.get(3).unwrap_or(&0) + n.get(4).unwrap_or(&0))
    };
    let (mut old, mut then, mut bytes, mut since) = (everyone(), clock(), moved(), std::time::Instant::now());
    let mut pause = 500;
    loop {
        std::thread::sleep(std::time::Duration::from_millis(pause));
        pause = 2000;
        let (all, now, more, passed) = (everyone(), clock(), moved(), since.elapsed().as_secs_f64().max(0.1));
        since = std::time::Instant::now();
        let total = now.0.saturating_sub(then.0).max(1) as f64;
        let share = |p: &One| old.get(&p.pid).filter(|o| o.start == p.start).map_or(0.0, |o| p.ticks.saturating_sub(o.ticks) as f64) / total * 100.0;
        let mut apps: BTreeMap<u32, Vec<&One>> = BTreeMap::new();
        for p in all.values() { apps.entry(leader(&all, p.pid)).or_default().push(p); }
        let mut rows = Vec::new();
        for (id, mut group) in apps {
            let Some(head) = all.get(&id) else { continue };
            let (cpu, memory) = (group.iter().map(|p| share(p)).sum::<f64>(), group.iter().map(|p| p.memory).sum::<u64>());
            if !head.mine && cpu < 0.05 && memory < 20_000_000 { continue; }
            group.sort_by(|a, b| share(b).total_cmp(&share(a)).then(b.memory.cmp(&a.memory)));
            let key = |p: &One| text(format!("{}:{}", p.pid, p.start));
            rows.push(Map(vec![("key", key(head)), ("name", text(called(head))), ("unit", text(unit(id))), ("mine", Bool(head.mine)), ("needed", Bool(NEEDED.contains(&head.name.as_str()))),
                ("cpu", Number((cpu * 10.0).round() / 10.0)), ("memory", Number(memory as f64)), ("pids", List(group.iter().map(|p| Number(f64::from(p.pid))).collect())), ("all", List(group.iter().map(|p| key(p)).collect())),
                ("parts", List(group.iter().take(8).map(|p| Map(vec![("key", key(p)), ("name", text(called(p))), ("cpu", Number((share(p) * 10.0).round() / 10.0)), ("memory", Number(p.memory as f64))])).collect()))]));
        }
        let info = read(Path::new("/proc/meminfo"));
        let amount = |k: &str| info.lines().find_map(|l| l.strip_prefix(k)?.split_whitespace().next()?.parse::<f64>().ok()).unwrap_or(0.0) * 1024.0;
        let (warm, fan) = heat();
        let rate = |i: usize| Number(((more[i] - bytes[i]).max(0.0) / passed).round());
        let mut out = String::new();
        Map(vec![("cpu", Number((100.0 - now.1.saturating_sub(then.1) as f64 / total * 100.0).clamp(0.0, 100.0).round())), ("memory", Number(amount("MemTotal:") - amount("MemAvailable:"))), ("room", Number(amount("MemTotal:"))),
            ("swap", Number(amount("SwapTotal:") - amount("SwapFree:"))), ("warm", Number(warm.round())), ("fan", Number(fan)), ("down", rate(0)), ("up", rate(1)), ("reads", rate(2)), ("writes", rate(3)), ("apps", List(rows))]).write(&mut out);
        out.push('\n');
        let mut pipe = std::io::stdout().lock();
        if pipe.write_all(out.as_bytes()).and_then(|()| pipe.flush()).is_err() { std::process::exit(0); }
        (old, then, bytes) = (all, now, more);
    }
}
/// Asks programs to close, or makes them. The time each started is checked, because a number is used again later.
fn end(force: bool, keys: &[&str]) -> bool {
    let me = me();
    let ids: Vec<String> = keys.iter().filter_map(|k| {
        let (pid, start) = k.split_once(':')?;
        let p = one(pid.parse().ok()?, me)?;
        (p.start.to_string() == start && p.mine && !NEEDED.contains(&p.name.as_str())).then(|| p.pid.to_string())
    }).collect();
    !ids.is_empty() && Command::new("/bin/kill").arg(if force { "-KILL" } else { "-TERM" }).args(&ids).status().is_ok_and(|s| s.success())
}

fn main() {
    let words: Vec<String> = env::args().skip(1).collect();
    let words: Vec<&str> = words.iter().map(String::as_str).collect();
    let p = places();
    let answer = match words[..] {
        ["cursors"] => cursors(&p, None),
        ["cursor", id] => cursors(&p, Some(id)),
        ["defaults"] => defaults(&p, None),
        ["defaults", end] => defaults(&p, Some(end)),
        ["choose", id, ref types @ ..] => std::process::exit(i32::from(!choose(&p, id, types))),
        ["startup"] => startup(&p),
        ["wallpapers"] => wallpapers(&p),
        ["layouts"] => layouts(),
        ["region"] => region(),
        ["printers"] => printers(),
        ["about"] => about(&p),
        ["phones"] => phones(),
        ["load"] => load(),
        ["end", "force", ref keys @ ..] => std::process::exit(i32::from(!end(true, keys))),
        ["end", ref keys @ ..] => std::process::exit(i32::from(!end(false, keys))),
        ["updates"] => Number(said(&["apt", "list", "--upgradable"]).lines().filter(|l| l.contains('/')).count() as f64),
        ["add", id] => {
            let file = format!("{id}.desktop");
            let folder = p.config.join("autostart");
            // Only an app that is installed, so `id` can't lead anywhere else.
            let done = apps(&p).get(&file).is_some_and(|a| fs::create_dir_all(&folder).is_ok() && fs::copy(&a.file, folder.join(&file)).is_ok());
            std::process::exit(i32::from(!done));
        }
        ["drop", file] => {
            let file = Path::new(file);
            let ours = file.parent() == Some(&p.config.join("autostart")) && file.extension().is_some_and(|e| e == "desktop");
            std::process::exit(i32::from(!(ours && fs::remove_file(file).is_ok())));
        }
        _ => { eprintln!("desk-ask cursors | cursor NAME | defaults [.END] | choose ID TYPE... | startup | add ID | drop FILE | wallpapers | layouts | region | printers | about | updates | phones | load | end [force] PID:START..."); std::process::exit(2); }
    };
    let mut out = String::new();
    answer.write(&mut out);
    println!("{out}");
}
