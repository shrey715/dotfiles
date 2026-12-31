//! desk-store: apps from Flathub, Ubuntu and AppImages, for the store (quickshell/store) and the window that installs a file.
//! It reads the lists apt and Flatpak keep on this computer, so looking for an app asks nobody on the network. Only which apps are
//! popular comes from Flathub, once a day.
//!
//!   desk-store find WORDS | kind KIND | front    apps, as JSON. `front` is the first page
//!   desk-store about flatpak|apt ID              the long text, and what the app may do
//!   desk-store have                              what is installed
//!   desk-store look FILE                         what an AppImage, a .deb, a .flatpak or a .flatpakref is, without starting it
//!   desk-store plan add|del apt|deb NAME         what apt would do
//!   desk-store add|del flatpak|apt|deb|bundle|image NAME     does it, and says how far it is
//!   desk-store fresh [FILE]                      which AppImages have a newer version
//!   desk-store renew FILE                        gets it, and only keeps it when its checksum is right
//!
//! Build: rustc -O -C panic=abort -C strip=symbols -C overflow-checks=on desk-store.rs
#![forbid(unsafe_code)]

use std::collections::{HashMap, HashSet};
use std::env;
use std::fs::{self, File};
use std::io::{BufRead, BufReader, Read, Seek, SeekFrom, Write};
use std::os::unix::fs::{MetadataExt, PermissionsExt};
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio, exit};
use std::thread;
use std::time::UNIX_EPOCH;

type Res<T> = Result<T, String>;

fn home() -> PathBuf {
    env::var_os("HOME").map_or_else(|| PathBuf::from("/"), PathBuf::from)
}
fn within(name: &str, or: &str) -> PathBuf {
    env::var_os(name).filter(|v| !v.is_empty()).map_or_else(|| home().join(or), PathBuf::from)
}
fn quoted(text: &str) -> String {
    let mut out = String::from("\"");
    for c in text.chars() {
        match c {
            '"' => out.push_str("\\\""),
            '\\' => out.push_str("\\\\"),
            '\n' => out.push_str("\\n"),
            c if (c as u32) < 0x20 => out.push(' '),
            c => out.push(c),
        }
    }
    out.push('"');
    out
}
fn list(items: impl IntoIterator<Item = String>) -> String {
    format!("[{}]", items.into_iter().collect::<Vec<_>>().join(","))
}
/// What a program says, in English and without a question
fn said(program: &str, args: &[&str]) -> String {
    Command::new(program).args(args).env("LC_ALL", "C.UTF-8").stdin(Stdio::null()).stderr(Stdio::null()).output().map_or(String::new(), |o| String::from_utf8_lossy(&o.stdout).into_owned())
}

// ---- the list of all apps

#[derive(Clone, Default)]
struct App {
    kind: String, // flatpak or apt
    id: String,   // what installs it
    desk: String, // its .desktop file, without the ending
    name: String,
    text: String,
    cats: String,
    icon: String,
    shots: String,
    version: String,
    date: u64,
    maker: String,
    license: String,
    home: String,
    words: String,
    known: u64, // into how many languages it was translated: nobody counts how often an app is used, but this comes close
    color: String, // of its maker's choice, for the card it stands on
    checked: bool, // Flathub knows that the app is from who it says
}
impl App {
    fn line(&self) -> String {
        let clean = |t: &str| t.replace(['\t', '\n', '\r'], " ");
        [&self.kind, &self.id, &self.desk, &self.name, &self.text, &self.cats, &self.icon, &self.shots, &self.version, &self.date.to_string(), &self.maker, &self.license, &self.home, &self.words, &self.known.to_string(), &self.color, &String::from(if self.checked { "1" } else { "" })].map(|t| clean(t)).join("\t")
    }
    fn read(line: &str) -> Option<App> {
        let f: Vec<&str> = line.split('\t').collect();
        let [kind, id, desk, name, text, cats, icon, shots, version, date, maker, license, home, words, known, color, checked] = f[..] else { return None };
        let s = str::to_owned;
        Some(App { kind: s(kind), id: s(id), desk: s(desk), name: s(name), text: s(text), cats: s(cats), icon: s(icon), shots: s(shots), version: s(version), date: date.parse().unwrap_or(0), maker: s(maker), license: s(license), home: s(home), words: s(words), known: known.parse().unwrap_or(0), color: s(color), checked: checked == "1" })
    }
}

fn plain(text: &str) -> String {
    let mut out = text.split_whitespace().collect::<Vec<_>>().join(" ");
    for (from, to) in [("&lt;", "<"), ("&gt;", ">"), ("&quot;", "\""), ("&apos;", "'"), ("&#39;", "'"), ("&amp;", "&")] {
        if out.contains('&') {
            out = out.replace(from, to);
        }
    }
    out
}
fn between<'a>(text: &'a str, from: &str, to: &str) -> Option<&'a str> {
    let start = text.find(from)? + from.len();
    Some(&text[start..start + text[start..].find(to)?])
}
/// The value of an attribute in the tag that `text` starts with
fn attribute<'a>(text: &'a str, name: &str) -> &'a str {
    let tag = &text[..text.find('>').unwrap_or(text.len())];
    between(tag, &format!(" {name}=\""), "\"").unwrap_or("")
}

/// Flathub's list: one large XML file, of which each app is a part of its own
fn flathub(file: &Path) -> Vec<App> {
    let Ok(all) = fs::read_to_string(file) else { return Vec::new() };
    let icons = file.parent().map(|p| p.join("icons/128x128")).unwrap_or_default();
    let have: HashSet<String> = fs::read_dir(&icons).into_iter().flatten().flatten().map(|e| e.file_name().to_string_lossy().into_owned()).collect();
    let parts: Vec<&str> = all.split("<component ").skip(1).collect();
    let each = parts.len().div_ceil(thread::available_parallelism().map_or(4, |n| n.get().min(8))).max(1);
    thread::scope(|s| {
        let work: Vec<_> = parts.chunks(each).map(|some| (some, &icons, &have)).map(|(some, icons, have)| s.spawn(move || some.iter().filter_map(|p| flathub_app(p, icons, have)).collect::<Vec<_>>())).collect();
        work.into_iter().flat_map(|w| w.join().unwrap_or_default()).collect()
    })
}
fn flathub_app(part: &str, icons: &Path, have: &HashSet<String>) -> Option<App> {
    if !matches!(attribute(&format!(" {part}"), "type"), "desktop-application" | "desktop") {
        return None;
    }
    // What the maker says comes after the app's own name, and has a name in it as well.
    let id = plain(between(part, "<id>", "</id>")?);
    let bundle = part.split("<bundle ").nth(1).and_then(|b| between(b, ">", "</bundle>")).unwrap_or("");
    let app = bundle.split('/').nth(1).map_or_else(|| id.trim_end_matches(".desktop").to_owned(), str::to_owned);
    let shots: Vec<&str> = part
        .split("<screenshot")
        .skip(1)
        .filter(|s| !s.starts_with('s'))
        .filter_map(|s| {
            let images: Vec<&str> = s.split("<image").skip(1).filter(|i| attribute(i, "xml:lang").is_empty()).collect();
            let wide = |i: &&&str| attribute(i, "width").parse::<u32>().is_ok_and(|w| (600..1300).contains(&w)) && matches!(attribute(i, "scale"), "" | "1");
            images.iter().find(wide).or(images.first()).and_then(|i| between(i, ">", "</image>")).map(str::trim)
        })
        .filter(|u| u.starts_with("https://"))
        .take(6)
        .collect();
    let release = part.split("<release ").nth(1).map(|r| format!(" {r}")).unwrap_or_default();
    let icon = [format!("{app}.png"), format!("{id}.png")].into_iter().find(|n| have.contains(n)).map(|n| icons.join(n).to_string_lossy().into_owned()).unwrap_or_default();
    Some(App {
        kind: "flatpak".into(),
        desk: part.split("<launchable ").nth(1).and_then(|l| between(l, ">", "</launchable>")).map_or_else(|| app.clone(), |d| d.trim().trim_end_matches(".desktop").to_owned()),
        id: app,
        name: plain(between(part, "<name>", "</name>")?),
        text: plain(between(part, "<summary>", "</summary>").unwrap_or("")),
        cats: part.split("<category>").skip(1).filter_map(|c| c.split('<').next()).collect::<Vec<_>>().join(";"),
        icon,
        shots: shots.join(" "),
        version: attribute(&release, "version").to_owned(),
        date: attribute(&release, "timestamp").parse().unwrap_or(0),
        maker: part.split("<developer").nth(1).and_then(|d| between(d, "<name>", "</name>")).map(plain).unwrap_or_default(),
        license: plain(between(part, "<project_license>", "</project_license>").unwrap_or("")),
        home: part.split("<url ").skip(1).map(|u| format!(" {u}")).find(|u| attribute(u, "type") == "homepage").and_then(|u| between(&u, ">", "</url>").map(plain)).unwrap_or_default(),
        words: part.split("<keyword>").skip(1).filter_map(|c| c.split('<').next()).take(20).map(plain).collect::<Vec<_>>().join(" "),
        known: part.matches("<summary xml:lang").count() as u64,
        color: between(part, "<branding>", "</branding>").map_or(String::new(), |b| {
            let all: Vec<&str> = b.split("<color").skip(1).collect();
            all.iter().find(|c| attribute(c, "scheme_preference") == "dark").or(all.first()).and_then(|c| between(c, ">", "<")).map(str::trim).filter(|c| c.len() == 7 && c.starts_with('#') && c[1..].chars().all(|h| h.is_ascii_hexdigit())).unwrap_or("").to_owned()
        }),
        checked: part.contains(r#"<value key="flathub::verification::verified">true"#),
    })
}

/// Ubuntu's lists are YAML, always written in the same simple way: https://www.freedesktop.org/software/appstream/docs/chap-DistroData.html
fn ubuntu(file: &Path) -> Vec<App> {
    let text = if file.extension().is_some_and(|e| e == "gz") { said("zcat", &[&file.to_string_lossy()]) } else { fs::read_to_string(file).unwrap_or_default() };
    let mut parts = text.split("\n---\n");
    let head = parts.next().unwrap_or("");
    let first = |key: &str| head.lines().find_map(|l| l.strip_prefix(key)).map(|v| scalar(v)).unwrap_or_default();
    let (origin, media) = (first("Origin:"), first("MediaBaseUrl:"));
    let mut icons = HashMap::new();
    for size in ["128x128", "64x64"] {
        let at = PathBuf::from("/var/lib/swcatalog/icons").join(&origin).join(size);
        for e in fs::read_dir(&at).into_iter().flatten().flatten() {
            icons.entry(e.file_name().to_string_lossy().into_owned()).or_insert_with(|| e.path().to_string_lossy().into_owned());
        }
    }
    parts.filter_map(|p| ubuntu_app(p, &media, &icons)).collect()
}
fn scalar(text: &str) -> String {
    let t = text.trim();
    let t = t.strip_prefix('\'').and_then(|t| t.strip_suffix('\'')).map(|t| t.replace("''", "'")).unwrap_or_else(|| t.strip_prefix('"').and_then(|t| t.strip_suffix('"')).map_or_else(|| t.to_owned(), |t| t.replace("\\\"", "\"")));
    plain(&t)
}
fn ubuntu_app(part: &str, media: &str, icons: &HashMap<String, String>) -> Option<App> {
    // The lines below each key that stands at the start of one
    let mut keys: HashMap<&str, (&str, Vec<&str>)> = HashMap::new();
    let mut now = "";
    for line in part.lines() {
        if line.starts_with(' ') || line.starts_with('-') {
            if let Some(k) = keys.get_mut(now) {
                k.1.push(line);
            }
        } else if let Some((key, value)) = line.split_once(':') {
            now = key;
            keys.insert(key, (value.trim(), Vec::new()));
        }
    }
    let one = |key: &str| keys.get(key).map(|k| scalar(k.0)).unwrap_or_default();
    if !matches!(one("Type").as_str(), "desktop-application" | "desktop-app") {
        return None;
    }
    // In English. A long one goes on in the next lines, further in.
    let english = |key: &str| {
        let lines = &keys.get(key)?.1;
        let at = lines.iter().position(|l| l.starts_with("  C:"))?;
        let mut text = lines[at][4..].trim().trim_start_matches(">-").to_owned();
        for l in lines[at + 1..].iter().take_while(|l| l.starts_with("   ")) {
            text.push(' ');
            text.push_str(l.trim());
        }
        Some(scalar(&text))
    };
    let under = |key: &str| keys.get(key).map(|k| k.1.clone()).unwrap_or_default();
    let icon = under("Icon").iter().filter_map(|l| l.trim().trim_start_matches("- ").strip_prefix("name:")).map(scalar).find_map(|n| icons.get(&n).cloned()).unwrap_or_default();
    let mut shots = Vec::new();
    let mut whole = true; // a picture as it was sent in, not one of the small ones
    for l in under("Screenshots") {
        let l = l.trim().trim_start_matches("- ");
        if l.starts_with("default:") || l.starts_with("source-image:") {
            whole = true;
        } else if l.starts_with("thumbnails:") {
            whole = false;
        } else if let Some(url) = l.strip_prefix("url:").filter(|_| whole) {
            let url = scalar(url);
            shots.push(if url.starts_with("http") { url } else { format!("{media}/{url}") });
        }
    }
    shots.retain(|u| u.starts_with("https://"));
    shots.truncate(6);
    let package = one("Package");
    Some(App {
        kind: "apt".into(),
        desk: one("ID").trim_end_matches(".desktop").to_owned(),
        name: english("Name")?,
        text: english("Summary").unwrap_or_default(),
        cats: under("Categories").iter().map(|l| scalar(l.trim_start_matches(['-', ' ']))).collect::<Vec<_>>().join(";"),
        icon,
        shots: shots.join(" "),
        license: one("ProjectLicense"),
        home: under("Url").iter().find_map(|l| l.trim().strip_prefix("homepage:")).map(scalar).unwrap_or_default(),
        known: under("Summary").len() as u64,
        id: package,
        ..Default::default()
    })
}

fn sources() -> Vec<PathBuf> {
    let mut all = Vec::new();
    for base in [within("XDG_DATA_HOME", ".local/share").join("flatpak"), PathBuf::from("/var/lib/flatpak")] {
        let file = base.join("appstream/flathub/x86_64/active/appstream.xml");
        if file.exists() {
            all.push(file);
            break;
        }
    }
    let mut lists: Vec<PathBuf> = fs::read_dir("/var/lib/apt/lists").into_iter().flatten().flatten().map(|e| e.path()).filter(|p| p.to_string_lossy().contains("_dep11_Components-amd64.yml")).collect();
    lists.sort();
    all.extend(lists);
    all
}
/// All apps, from a small file made of the large lists. It is made again when one of those is newer.
fn apps() -> Vec<App> {
    let from = sources();
    let stamp = from.iter().map(|p| fs::canonicalize(p).ok().and_then(|p| fs::metadata(&p).ok().map(|m| format!("{}={}:{}", p.display(), m.mtime().max(m.ctime()), m.len()))).unwrap_or_default()).collect::<Vec<_>>().join("|");
    let kept = within("XDG_CACHE_HOME", ".cache").join("desk-store/apps.tsv");
    if let Ok(text) = fs::read_to_string(&kept) {
        if let Some(rest) = text.strip_prefix(&format!("4 {stamp}\n")) {
            return rest.lines().filter_map(App::read).collect();
        }
    }
    let mut all: Vec<App> = thread::scope(|s| {
        let work: Vec<_> = from.iter().map(|p| s.spawn(|| if p.extension().is_some_and(|e| e == "xml") { flathub(p) } else { ubuntu(p) })).collect();
        work.into_iter().flat_map(|w| w.join().unwrap_or_default()).collect()
    });
    // Updates come after what Ubuntu had at first, and say the same again.
    let mut seen = HashSet::new();
    all.retain(|a| !a.id.is_empty() && seen.insert((a.kind.clone(), a.id.clone(), a.desk.clone())));
    let _ = fs::create_dir_all(kept.parent().unwrap_or(Path::new("/")));
    let part = kept.with_extension(format!("new{}", std::process::id()));
    let text = format!("4 {stamp}\n{}\n", all.iter().map(App::line).collect::<Vec<_>>().join("\n"));
    if fs::write(&part, text).is_ok() {
        let _ = fs::rename(&part, &kept);
    }
    all
}

/// The same app from two places is one, with both of them to choose from.
fn show(apps: &[&App], most: usize) {
    println!("{}", cards(apps, most));
}
fn cards(apps: &[&App], most: usize) -> String {
    let mut order: Vec<String> = Vec::new();
    let mut groups: HashMap<String, Vec<&App>> = HashMap::new();
    for a in apps {
        let key = a.name.to_lowercase();
        groups.entry(key.clone()).or_insert_with(|| { order.push(key); Vec::new() }).push(a);
    }
    let out = order.iter().take(most).map(|k| {
        let all = &groups[k];
        // Flathub's text and pictures are looked after by who makes the app.
        let best = all.iter().find(|a| a.kind == "flatpak").unwrap_or(&all[0]);
        let icon = all.iter().map(|a| &a.icon).find(|i| !i.is_empty()).cloned().unwrap_or_default();
        let from = list(all.iter().map(|a| format!(r#"{{"kind":{},"id":{},"desk":{},"version":{}}}"#, quoted(&a.kind), quoted(&a.id), quoted(&a.desk), quoted(&a.version))));
        format!(
            r#"{{"name":{},"text":{},"icon":{},"shots":{},"cats":{},"version":{},"date":{},"maker":{},"license":{},"home":{},"color":{},"checked":{},"from":{from}}}"#,
            quoted(&best.name), quoted(&best.text), quoted(&icon), list(best.shots.split(' ').filter(|s| !s.is_empty()).map(quoted)), quoted(&best.cats), quoted(&best.version), best.date, quoted(&best.maker), quoted(&best.license), quoted(&best.home), quoted(&best.color), best.checked
        )
    });
    list(out)
}
fn find(words: &str) {
    let all = apps();
    let words: Vec<String> = words.to_lowercase().split_whitespace().map(str::to_owned).collect();
    if words.is_empty() {
        return println!("[]");
    }
    let starts = |text: &str, w: &str| text.split(|c: char| !c.is_alphanumeric()).any(|t| t.starts_with(w));
    let mut good: Vec<(u32, &App)> = all
        .iter()
        .filter_map(|a| {
            let (name, text, more) = (a.name.to_lowercase(), a.text.to_lowercase(), format!("{} {} {}", a.words, a.id, a.cats).to_lowercase());
            let mut rank = 0;
            for w in &words {
                rank += if name == *w { 0 } else if name.starts_with(w.as_str()) { 1 } else if starts(&name, w) { 3 } else if starts(&text, w) { 8 } else if starts(&more, w) { 12 } else if name.contains(w.as_str()) { 14 } else { return None };
            }
            Some((rank * 10 + u32::from(a.icon.is_empty()) * 5 + u32::from(a.shots.is_empty()) * 3, a))
        })
        .collect();
    good.sort_by(|a, b| (a.0 * 4).saturating_sub(a.1.known.min(40) as u32).cmp(&(b.0 * 4).saturating_sub(b.1.known.min(40) as u32)).then(b.1.date.cmp(&a.1.date)));
    show(&good.iter().map(|g| g.1).collect::<Vec<_>>(), 60);
}
fn kind(name: &str) {
    let all = apps();
    let wanted: &[&str] = match name {
        "sound" => &["AudioVideo", "Audio", "Video"],
        "pictures" => &["Graphics", "Photography"],
        "office" => &["Office"],
        "internet" => &["Network"],
        "code" => &["Development"],
        "games" => &["Game"],
        "learning" => &["Education", "Science"],
        "tools" => &["Utility", "System"],
        _ => &[],
    };
    let mut good: Vec<&App> = all.iter().filter(|a| !a.icon.is_empty() && a.cats.split(';').any(|c| wanted.contains(&c))).collect();
    // First what people on Flathub use, then what is known in many languages
    let names: &[&str] = match name { "sound" => &["audiovideo"], "pictures" => &["graphics"], "office" => &["office"], "internet" => &["network"], "code" => &["development"], "games" => &["game"], "learning" => &["education", "science"], "tools" => &["utility", "system"], _ => &[] };
    let rank: HashMap<String, usize> = thread::scope(|s| names.iter().map(|n| s.spawn(move || liked(&format!("category/{n}")))).collect::<Vec<_>>().into_iter().flat_map(|w| w.join().unwrap_or_default().into_iter().enumerate().collect::<Vec<_>>()).map(|(i, id)| (id, i)).collect());
    let place = |a: &App| if a.kind == "flatpak" { rank.get(&a.id).copied().unwrap_or(1000) } else { 1000 };
    good.sort_by(|a, b| place(a).cmp(&place(b)).then(b.known.cmp(&a.known)).then(b.date.cmp(&a.date)));
    show(&good, 240);
}
/// What Flathub says is used most, trending or liked in a kind. It is asked once a day, and without it what was known last is used.
fn liked(name: &str) -> Vec<String> {
    let kept = within("XDG_CACHE_HOME", ".cache").join(format!("desk-store/{}.txt", name.replace('/', "-")));
    let read = || fs::read_to_string(&kept).map(|t| t.lines().map(str::to_owned).collect::<Vec<_>>()).unwrap_or_default();
    let new = fs::metadata(&kept).and_then(|m| m.modified()).ok().and_then(|t| t.elapsed().ok()).is_some_and(|t| t.as_secs() < 86400);
    if new {
        return read();
    }
    let Ok(json) = curl(&[&format!("https://flathub.org/api/v2/collection/{name}?page=1&per_page=60")]) else { return read() };
    let text = String::from_utf8_lossy(&json).into_owned();
    let ids: Vec<String> = text.split(r#""app_id":"#).skip(1).filter_map(|t| t.trim_start().strip_prefix('"')?.split('"').next()).filter(|i| i.contains('.') && i.chars().all(|c| c.is_ascii_alphanumeric() || "._-".contains(c))).map(str::to_owned).collect();
    if ids.is_empty() {
        return read();
    }
    let _ = fs::create_dir_all(kept.parent().unwrap_or(Path::new("/"))).and_then(|()| fs::write(&kept, ids.join("\n")));
    ids
}
/// The first page: a few large ones, what is popular, one for today, two with their pictures, and rows for what one wants to do
fn front() {
    let names = ["popular", "trending", "category/game", "category/graphics", "category/audiovideo", "category/office", "category/development"];
    let (all, lists) = thread::scope(|s| {
        let asked: Vec<_> = names.iter().map(|n| s.spawn(move || liked(n))).collect();
        (apps(), asked.into_iter().map(|a| a.join().unwrap_or_default()).collect::<Vec<_>>())
    });
    let by: HashMap<&str, &App> = all.iter().filter(|a| a.kind == "flatpak").map(|a| (a.id.as_str(), a)).collect();
    let known = |i: usize| lists[i].iter().filter_map(|id| by.get(id.as_str()).copied()).filter(|a| !a.icon.is_empty()).collect::<Vec<_>>();
    let (popular, trending) = (known(0), known(1));
    // Without the network: those that are translated into the most languages
    let mut spare: Vec<&App> = by.values().copied().filter(|a| !a.icon.is_empty() && !a.shots.is_empty()).collect();
    spare.sort_by(|a, b| b.known.cmp(&a.known).then(a.id.cmp(&b.id)));
    let showy = |a: &&App| !a.color.is_empty() && !a.shots.is_empty();
    let mut used: HashSet<&str> = HashSet::new();
    let mut take = |from: &mut dyn Iterator<Item = &'_ App>, n: usize| -> Vec<String> {
        let mut out = Vec::new();
        for a in from { if out.len() == n { break } if used.insert(by.get_key_value(a.id.as_str()).map_or("", |k| k.0)) { out.push(a.id.clone()) } }
        out
    };
    let day = (std::time::SystemTime::now().duration_since(UNIX_EPOCH).map_or(0, |d| d.as_secs()) / 86400) as usize;
    let heroes = take(&mut popular.iter().copied().filter(showy).take(3).chain(trending.iter().copied().filter(showy).take(4)).chain(spare.iter().copied().filter(showy)), 5);
    let pool: Vec<&App> = popular.iter().chain(&trending).copied().filter(|a| showy(a) && !heroes.contains(&a.id)).collect();
    let turn = if pool.is_empty() { 0 } else { day % pool.len() };
    let today = take(&mut pool.iter().cycle().skip(turn).take(pool.len()).copied().chain(spare.iter().copied().filter(showy)), 1);
    let stories = take(&mut pool.iter().cycle().skip(turn + 3).take(pool.len()).copied().chain(spare.iter().copied()), 2);
    let json = |ids: &[String]| cards(&ids.iter().filter_map(|i| by.get(i.as_str()).copied()).collect::<Vec<_>>(), ids.len());
    let row = |i: &[usize], n: usize| {
        let lists: Vec<Vec<&App>> = i.iter().map(|i| known(*i)).collect();
        let mut seen = HashSet::new();
        let mixed: Vec<&App> = (0..60).flat_map(|k| lists.iter().filter_map(move |l| l.get(k).copied())).filter(|a| seen.insert(a.id.as_str())).take(n).collect();
        cards(&mixed, n)
    };
    let best: Vec<&App> = if popular.is_empty() { spare.iter().copied().take(9).collect() } else { popular.iter().copied().take(9).collect() };
    println!(
        r#"{{"heroes":{},"popular":{},"today":{},"stories":{},"games":{},"create":{},"watch":{},"work":{},"trending":{}}}"#,
        json(&heroes), cards(&best, 9), json(&today), json(&stories), row(&[2], 12), row(&[3], 12), row(&[4], 12), row(&[5, 6], 12), cards(&trending.iter().copied().filter(|a| !heroes.contains(&a.id)).take(12).collect::<Vec<_>>(), 12)
    );
}

fn about(what: &str, id: &str) {
    let mut text = String::new();
    let mut may = String::from("[]");
    let mut size = String::new();
    if what == "apt" {
        let said = said("apt-cache", &["show", "--no-all-versions", id]);
        let mut on = false;
        for l in said.lines() {
            if on {
                if let Some(l) = l.strip_prefix(' ') {
                    if l == "." { text.push_str("\n\n") } else { text.push_str(if l.starts_with([' ', '*', '-']) { "\n" } else { " " }); text.push_str(l.trim()) }
                    continue;
                }
                break;
            }
            if let Some(n) = l.strip_prefix("Size: ") {
                size = n.to_owned();
            }
            on = l.starts_with("Description");
        }
    } else {
        // The network is asked here: how large it is, and what it may do.
        let more = id.to_owned();
        let asked = thread::spawn(move || (said("flatpak", &["remote-info", "flathub", &more]), said("flatpak", &["remote-info", "--show-metadata", "flathub", &more])));
        for file in sources().iter().filter(|p| p.extension().is_some_and(|e| e == "xml")) {
            let all = fs::read_to_string(file).unwrap_or_default();
            if let Some(part) = all.split("<component ").skip(1).find(|p| between(p, "<id>", "</id>").is_some_and(|i| i.trim_end_matches(".desktop") == id)) {
                if let Some(d) = between(part, "<description>", "</description>") {
                    let mut out = String::new();
                    for bit in d.split('<') {
                        let (tag, words) = bit.split_once('>').unwrap_or(("", bit));
                        match tag {
                            "p" => out.push_str("\n\n"),
                            "li" => out.push_str("\n•  "),
                            _ => {}
                        }
                        let words = plain(words);
                        if !words.is_empty() {
                            if !out.ends_with(['\n', ' ']) && !out.is_empty() && !tag.starts_with('/') { out.push(' ') }
                            out.push_str(&words);
                        }
                    }
                    text = out;
                }
            }
        }
        let (info, meta) = asked.join().unwrap_or_default();
        size = info.lines().find_map(|l| l.trim().strip_prefix("Download:")).unwrap_or("").replace('\u{a0}', " ").trim().to_owned();
        may = permissions(&meta);
    }
    println!(r#"{{"text":{},"size":{},"may":{may}}}"#, quoted(text.trim()), quoted(&size));
}
/// What a Flatpak may do, in words
fn permissions(meta: &str) -> String {
    let get = |key: &str| meta.lines().skip_while(|l| *l != "[Context]").skip(1).take_while(|l| !l.starts_with('[')).find_map(|l| l.strip_prefix(key)).unwrap_or("").split(';').map(str::to_owned).filter(|s| !s.is_empty()).collect::<Vec<_>>();
    let (shared, devices, files) = (get("shared="), get("devices="), get("filesystems="));
    let mut out = Vec::new();
    if shared.iter().any(|s| s == "network") { out.push("Use the network".to_owned()) }
    if files.iter().any(|f| f.starts_with("host") && !f.ends_with(":ro") || f == "home") { out.push("Change all your files".to_owned()) }
    else if files.iter().any(|f| f == "host:ro" || f == "home:ro") { out.push("Read all your files".to_owned()) }
    let own: Vec<String> = files.iter().filter(|f| f.starts_with("xdg-") && !f.starts_with("xdg-run") && !f.starts_with("xdg-config") && !f.starts_with("xdg-data") || f.starts_with("~/") || f.starts_with('/')).map(|f| { let n = f.split(':').next().unwrap_or(f); let n = n.strip_prefix("xdg-").unwrap_or(n); let mut c = n.chars(); c.next().map_or(String::new(), |a| a.to_uppercase().collect::<String>() + c.as_str()) }).take(4).collect();
    if !own.is_empty() { out.push(format!("Use {}", own.join(", "))) }
    if devices.iter().any(|d| d == "all") { out.push("Use all devices, such as the camera".to_owned()) }
    if get("sockets=").iter().any(|s| s == "system-bus" || s == "session-bus") { out.push("Talk to all other programs".to_owned()) }
    if meta.contains("[Context]") && out.is_empty() { out.push("Nothing outside of its own folder".to_owned()) }
    list(out.iter().map(|t| quoted(t)))
}

// ---- what is installed

fn installed() {
    let all: HashMap<(String, String), App> = apps().into_iter().map(|a| ((a.kind.clone(), a.id.clone()), a)).collect();
    let one = |kind: &str, id: &str, version: &str| {
        let a = all.get(&(kind.to_owned(), id.to_owned()))?;
        Some(format!(r#"{}:{{"version":{},"name":{},"icon":{},"desk":{}}}"#, quoted(id), quoted(version), quoted(&a.name), quoted(&a.icon), quoted(&a.desk)))
    };
    let flat = said("flatpak", &["list", "--app", "--columns=application,version,name"]);
    let flat = flat
        .lines()
        .filter_map(|l| {
            let mut f = l.split('\t');
            let (id, version, name) = (f.next().filter(|i| i.contains('.'))?, f.next().unwrap_or(""), f.next().unwrap_or(""));
            // One that isn't from Flathub is known by its own words only.
            Some(one("flatpak", id, version).unwrap_or_else(|| format!(r#"{}:{{"version":{},"name":{},"icon":"","desk":{}}}"#, quoted(id), quoted(version), quoted(if name.is_empty() { id } else { name }), quoted(id))))
        })
        .collect::<Vec<_>>();
    let deb = said("dpkg-query", &["-W", "-f", "${db:Status-Abbrev}\t${Package}\t${Version}\n"]);
    let deb = deb.lines().filter_map(|l| l.strip_prefix("ii \t")).filter_map(|l| l.split_once('\t')).filter_map(|(n, v)| one("apt", n, v)).collect::<Vec<_>>();
    println!(r#"{{"flatpak":{{{}}},"apt":{{{}}},"images":{}}}"#, flat.join(","), deb.join(","), list(images().iter().map(|i| i.json())));
}

// ---- AppImages

fn folder() -> PathBuf {
    home().join("AppImages")
}
fn is_image(path: &Path) -> bool {
    let mut head = [0; 11];
    File::open(path).and_then(|mut f| f.read_exact(&mut head)).is_ok() && head.starts_with(b"\x7fELF") && head[8..10] == *b"AI"
}
#[derive(Default, Clone)]
struct Image {
    file: PathBuf,
    name: String,
    text: String,
    version: String,
    icon: String,
    launcher: String, // where its entry in the launcher is
}
impl Image {
    fn json(&self) -> String {
        let size = fs::metadata(&self.file).map_or(0, |m| m.len());
        format!(r#"{{"file":{},"name":{},"text":{},"version":{},"icon":{},"launcher":{},"size":{size}}}"#, quoted(&self.file.to_string_lossy()), quoted(&self.name), quoted(&self.text), quoted(&self.version), quoted(&self.icon), quoted(&self.launcher))
    }
}
fn entries() -> PathBuf {
    within("XDG_DATA_HOME", ".local/share").join("applications")
}
fn value(text: &str, key: &str) -> String {
    text.lines().skip_while(|l| l.trim() != "[Desktop Entry]").skip(1).take_while(|l| !l.starts_with('[')).find_map(|l| l.strip_prefix(key)?.trim_start().strip_prefix('=')).unwrap_or("").trim().to_owned()
}
/// A name as it stands in the name of a file: "Modrinth App_0.23.1_amd64.appimage" is Modrinth App, 0.23.1
fn guess(file: &Path) -> (String, String) {
    let stem = file.file_stem().map(|s| s.to_string_lossy().into_owned()).unwrap_or_default();
    let parts: Vec<&str> = stem.split(['_', '-']).collect();
    let at = parts.iter().position(|p| p.trim_start_matches('v').starts_with(|c: char| c.is_ascii_digit()) && p.contains('.'));
    let name = parts[..at.unwrap_or(parts.len())].iter().filter(|p| !matches!(p.to_lowercase().as_str(), "x86" | "64" | "amd64" | "linux")).copied().collect::<Vec<_>>().join(" ");
    (if name.is_empty() { stem.clone() } else { name }, at.map_or(String::new(), |i| parts[i].trim_start_matches('v').to_owned()))
}
fn images() -> Vec<Image> {
    let mut known: HashMap<PathBuf, Image> = HashMap::new();
    for e in fs::read_dir(entries()).into_iter().flatten().flatten().map(|e| e.path()).filter(|p| p.file_name().is_some_and(|n| n.to_string_lossy().starts_with("appimage-"))) {
        let text = fs::read_to_string(&e).unwrap_or_default();
        let file = PathBuf::from(value(&text, "X-Desk-AppImage"));
        if file.is_file() {
            known.insert(file.clone(), Image { file, name: value(&text, "Name"), text: value(&text, "Comment"), version: value(&text, "X-Desk-Version"), icon: value(&text, "Icon"), launcher: e.to_string_lossy().into_owned() });
        }
    }
    let mut all: Vec<Image> = fs::read_dir(folder()).into_iter().flatten().flatten().map(|e| e.path()).filter(|p| p.is_file() && is_image(p) && !known.contains_key(p)).map(|file| { let (name, version) = guess(&file); let icon = Some(face(&file)).filter(|f| f.is_file()).map(|f| f.to_string_lossy().into_owned()).unwrap_or_default(); Image { file, name, version, icon, ..Default::default() } }).collect();
    all.extend(known.into_values());
    all.sort_by_key(|i| i.name.to_lowercase());
    all
}

/// Two sections of the program at the start of an AppImage: how long that is, and where updates are
fn sections(path: &Path) -> Option<(u64, String)> {
    let mut f = File::open(path).ok()?;
    let mut read = |at: u64, len: usize| -> Option<Vec<u8>> {
        let mut data = vec![0; len];
        f.seek(SeekFrom::Start(at)).ok()?;
        f.read_exact(&mut data).ok()?;
        Some(data)
    };
    let head = read(0, 64)?;
    if !head.starts_with(b"\x7fELF\x02\x01") {
        return None;
    }
    let number = |d: &[u8], at: usize, n: usize| d.get(at..at + n).map_or(0, |b| b.iter().rev().fold(0, |a, b| a << 8 | u64::from(*b)));
    let (table, size, count, names) = (number(&head, 40, 8), number(&head, 58, 2) as usize, number(&head, 60, 2) as usize, number(&head, 62, 2) as usize);
    if size < 64 || names >= count || count > 1000 {
        return None;
    }
    let all = read(table, size * count)?;
    let one = |i: usize| &all[i * size..i * size + 64];
    let words = read(number(one(names), 24, 8), (number(one(names), 32, 8) as usize).min(1 << 16))?;
    let mut from = String::new();
    for i in 0..count {
        let name = words.get(number(one(i), 0, 4) as usize..).unwrap_or(&[]);
        if name.starts_with(b".upd_info\0") {
            let text = read(number(one(i), 24, 8), (number(one(i), 32, 8) as usize).min(4096))?;
            from = String::from_utf8_lossy(&text).trim_matches(['\0', ' ', '\n']).to_owned();
        }
    }
    Some((table + (size * count) as u64, from))
}

struct Room(PathBuf);
impl Drop for Room {
    fn drop(&mut self) {
        let _ = fs::remove_dir_all(&self.0);
    }
}
/// A folder that is gone afterwards
fn room() -> Res<Room> {
    let at = within("XDG_CACHE_HOME", ".cache").join(format!("desk-store/look-{}", std::process::id()));
    fs::create_dir_all(&at).map_err(|e| e.to_string())?;
    Ok(Room(at))
}
/// A program that reads the file, locked in: it sees /usr, the file and this folder, and no network (bin/boxed)
fn boxed(file: &Path, name: &str, out: &Path, run: &[&str]) -> String {
    let mut c = Command::new("bwrap");
    c.args(["--unshare-all", "--die-with-parent", "--new-session", "--cap-drop", "ALL", "--clearenv", "--setenv", "PATH", "/usr/bin", "--setenv", "LANG", "C.UTF-8", "--ro-bind", "/usr", "/usr", "--symlink", "usr/bin", "/bin", "--symlink", "usr/lib", "/lib", "--symlink", "usr/lib64", "/lib64", "--proc", "/proc", "--dev", "/dev", "--tmpfs", "/tmp", "--ro-bind"]);
    c.arg(file).arg(format!("/{name}")).arg("--bind").arg(out).args(["/out", "--chdir", "/out"]).args(run);
    c.stdin(Stdio::null()).stderr(Stdio::null()).output().map_or(String::new(), |o| String::from_utf8_lossy(&o.stdout).into_owned())
}
/// The .desktop file and the picture out of an AppImage. It is not started: its files are read like those of an archive.
fn unpack(file: &Path) -> Res<(Image, String, Room)> {
    let (start, _) = sections(file).ok_or("This isn't an AppImage that can be read")?;
    let at = room()?;
    let inner = at.0.join("inner");
    {
        let mut from = File::open(file).map_err(|e| e.to_string())?;
        from.seek(SeekFrom::Start(start)).map_err(|e| e.to_string())?;
        std::io::copy(&mut from, &mut File::create(&inner).map_err(|e| e.to_string())?).map_err(|e| e.to_string())?;
    }
    let out = at.0.join("out");
    fs::create_dir_all(&out).map_err(|e| e.to_string())?;
    let get = |what: &[&str]| boxed(&inner, "inner", &out, &[&["7z", "x", "-y", "-bd", "-snl", "-spd", "/inner"], what].concat());
    boxed(&inner, "inner", &out, &["7z", "x", "-y", "-bd", "-snl", "/inner", "*.desktop", ".DirIcon", "*.png", "*.svg", "-x!*/*"]);
    // At the top there are often only links to where the files are.
    let follow = |name: &str| -> Option<PathBuf> {
        let mut now = PathBuf::from(name);
        for _ in 0..5 {
            let here = out.join(&now);
            match fs::symlink_metadata(&here) {
                Ok(m) if m.is_symlink() => {
                    let to = fs::read_link(&here).ok()?;
                    let mut next = PathBuf::new();
                    for p in now.parent().unwrap_or(Path::new("")).join(to.strip_prefix("/").unwrap_or(&to)).components() {
                        match p {
                            std::path::Component::ParentDir => { next.pop(); }
                            std::path::Component::Normal(n) => next.push(n),
                            _ => {}
                        }
                    }
                    if !out.join(&next).exists() { get(&[&next.to_string_lossy()]); }
                    now = next;
                }
                Ok(m) if m.is_file() => return Some(here),
                _ => return None,
            }
        }
        None
    };
    let mut names: Vec<String> = fs::read_dir(&out).into_iter().flatten().flatten().map(|e| e.file_name().to_string_lossy().into_owned()).collect();
    names.sort();
    let entry = names.iter().find(|n| n.ends_with(".desktop")).and_then(|n| follow(n)).and_then(|p| fs::read_to_string(p).ok()).unwrap_or_default();
    let wanted = value(&entry, "Icon");
    let icon = [format!("{wanted}.png"), format!("{wanted}.svg"), ".DirIcon".to_owned()].iter().chain(names.iter().filter(|n| n.ends_with(".png") || n.ends_with(".svg"))).find_map(|n| follow(n)).map(|p| p.to_string_lossy().into_owned()).unwrap_or_default();
    let (name, version) = guess(file);
    let own = value(&entry, "X-AppImage-Version");
    let image = Image { file: file.to_owned(), name: Some(value(&entry, "Name")).filter(|n| !n.is_empty()).unwrap_or(name), text: value(&entry, "Comment"), version: if own.is_empty() || own == "-" { version } else { own }, icon, launcher: String::new() };
    Ok((image, entry, at))
}
fn slug(name: &str) -> String {
    let s: String = name.to_lowercase().chars().map(|c| if c.is_alphanumeric() { c } else { '-' }).collect();
    s.split('-').filter(|p| !p.is_empty()).collect::<Vec<_>>().join("-")
}

/// What a file is that somebody wants to install
fn look(path: &str) -> Res<()> {
    let file = fs::canonicalize(path).map_err(|e| e.to_string())?;
    let end = file.extension().map(|e| e.to_string_lossy().to_lowercase()).unwrap_or_default();
    let size = fs::metadata(&file).map_or(0, |m| m.len());
    let say = |kind: &str, name: &str, text: &str, version: &str, icon: &str, more: &str| println!(r#"{{"kind":"{kind}","file":{},"size":{size},"name":{},"text":{},"version":{},"icon":{}{more}}}"#, quoted(&file.to_string_lossy()), quoted(name), quoted(text), quoted(version), quoted(icon));
    if is_image(&file) {
        let (i, entry, _at) = unpack(&file)?;
        // The picture outlives the folder it was unpacked to.
        let keep = within("XDG_CACHE_HOME", ".cache").join(format!("desk-store/icon-{}.{}", slug(&i.name), if i.icon.ends_with(".svg") { "svg" } else { "png" }));
        if !i.icon.is_empty() { let _ = fs::copy(&i.icon, &keep); }
        let old = images().into_iter().find(|o| !o.launcher.is_empty() && o.name == i.name);
        let from = sections(&file).map(|s| s.1).unwrap_or_default();
        say("image", &i.name, &i.text, &i.version, if i.icon.is_empty() { "" } else { keep.to_str().unwrap_or("") }, &format!(r#","had":{},"here":{},"updates":{},"cats":{}"#, quoted(&old.map(|o| if o.version.is_empty() { "?".into() } else { o.version }).unwrap_or_default()), file.starts_with(folder()), quoted(&from), quoted(&value(&entry, "Categories"))));
    } else if end == "deb" {
        let f = file.to_string_lossy();
        let field = |n: &str| said("dpkg-deb", &["-f", &f, n]).trim().to_owned();
        let name = field("Package");
        if name.is_empty() { return Err("This package is damaged".into()) }
        let about = field("Description");
        let (first, rest) = about.split_once('\n').unwrap_or((&about, ""));
        let had = said("dpkg-query", &["-W", "-f", "${db:Status-Abbrev}${Version}", &name]);
        // What runs as administrator while it is installed
        let scripts = said("dpkg-deb", &["-I", &f]);
        let runs: Vec<String> = ["preinst", "postinst", "prerm", "postrm"].iter().filter(|s| scripts.lines().any(|l| l.split_whitespace().any(|w| w == **s))).map(|s| quoted(s)).collect();
        say("deb", &name, first, &field("Version"), "", &format!(r#","had":{},"about":{},"maker":{},"home":{},"arch":{},"room":{},"runs":{}"#, quoted(had.strip_prefix("ii ").unwrap_or("")), quoted(&rest.lines().map(|l| if l.trim() == "." { "\n\n".into() } else { format!("{} ", l.trim()) }).collect::<String>()), quoted(&field("Maintainer")), quoted(&field("Homepage")), quoted(&field("Architecture")), field("Installed-Size").parse::<u64>().unwrap_or(0) * 1024, list(runs)));
    } else if end == "flatpak" {
        // The start of a bundle says what is in it.
        let mut head = vec![0; 1 << 20];
        let n = File::open(&file).and_then(|mut f| f.read(&mut head)).map_err(|e| e.to_string())?;
        let text = String::from_utf8_lossy(&head[..n]).into_owned();
        let id = text.split("app/").skip(1).find_map(|t| { let mut p = t.split('/'); let id = p.next()?; (id.contains('.') && id.len() < 200 && id.chars().all(|c| c.is_ascii_alphanumeric() || "._-".contains(c)) && matches!(p.next()?, "x86_64" | "aarch64" | "i386")).then(|| id.to_owned()) }).ok_or("This isn't a Flatpak app")?;
        let meta = text.find("[Application]").map(|i| text[i..].split('\0').next().unwrap_or("").to_owned()).unwrap_or_default();
        let known = apps().into_iter().find(|a| a.kind == "flatpak" && a.id == id).unwrap_or_default();
        let had = said("flatpak", &["info", &id]);
        say("bundle", if known.name.is_empty() { id.rsplit('.').next().unwrap_or(&id) } else { &known.name }, &known.text, "", &known.icon, &format!(r#","id":{},"had":{},"runtime":{},"may":{}"#, quoted(&id), quoted(had.lines().find_map(|l| l.trim().strip_prefix("Version:")).map_or(if had.is_empty() { "" } else { "?" }, str::trim)), quoted(meta.lines().find_map(|l| l.strip_prefix("runtime=")).unwrap_or("")), permissions(&meta)));
    } else if end == "flatpakref" {
        let text = fs::read_to_string(&file).map_err(|e| e.to_string())?;
        let get = |k: &str| text.lines().find_map(|l| l.strip_prefix(k)).unwrap_or("").trim().to_owned();
        let known = apps().into_iter().find(|a| a.kind == "flatpak" && a.id == get("Name=")).unwrap_or_default();
        say("ref", if known.name.is_empty() { &text[..0] } else { &known.name }, &known.text, &known.version, &known.icon, &format!(r#","id":{},"home":{},"had":"""#, quoted(&get("Name=")), quoted(&get("Url="))));
    } else {
        return Err("Only AppImage, .deb, .flatpak and .flatpakref can be installed".into());
    }
    Ok(())
}

// ---- installing

fn tell(part: f64, text: &str) {
    println!(r#"{{"part":{part:.3},"text":{}}}"#, quoted(text));
    let _ = std::io::stdout().flush();
}
/// Runs a program that shows how far it is, as on a terminal, and passes that on
fn watch(program: &str, args: &[&str]) -> Res<()> {
    let line = std::iter::once(program).chain(args.iter().copied()).map(|a| format!("'{}'", a.replace('\'', r"'\''"))).collect::<Vec<_>>().join(" ");
    let mut run = Command::new("script").args(["-qefc", &line, "/dev/null"]).env("LC_ALL", "C.UTF-8").env("COLUMNS", "120").env("TERM", "xterm").stdin(Stdio::null()).stdout(Stdio::piped()).stderr(Stdio::null()).spawn().map_err(|e| e.to_string())?;
    let mut wrong = String::new();
    let mut last = -1.0;
    let mut out = BufReader::new(run.stdout.take().ok_or("no output")?);
    let mut line = Vec::new();
    loop {
        line.clear();
        // Each step comes after a return without a new line.
        let mut byte = [0];
        while out.read(&mut byte).is_ok_and(|n| n == 1) && !matches!(byte[0], b'\r' | b'\n') { line.push(byte[0]) }
        if line.is_empty() && !matches!(byte[0], b'\r' | b'\n') { break }
        let text = String::from_utf8_lossy(&line);
        if let Some(e) = text.trim().strip_prefix("error:").or(text.trim().strip_prefix("E:")) { wrong = e.trim().to_owned() }
        if let Some(i) = text.find('%') {
            let n: String = text[..i].chars().rev().take_while(char::is_ascii_digit).collect::<String>().chars().rev().collect();
            if let Ok(n) = n.parse::<f64>() {
                if (n - last).abs() >= 1.0 { last = n; tell(n / 100.0, "") }
            }
        }
        if out.fill_buf().is_ok_and(<[u8]>::is_empty) { break }
    }
    match run.wait().map(|s| s.code()) {
        Ok(Some(0)) => Ok(()),
        _ => Err(if wrong.is_empty() { "It didn't work".into() } else { wrong }),
    }
}
/// apt tells how far it is on a channel of its own.
fn apt(args: &[&str]) -> Res<()> {
    let mut run = Command::new("pkexec").arg("/usr/bin/apt-get").args(["-y", "-o", "APT::Status-Fd=1", "-o", "DPkg::Lock::Timeout=120", "-o", "Dpkg::Options::=--force-confdef", "-o", "Dpkg::Options::=--force-confold"]).args(args).env("LC_ALL", "C.UTF-8").stdin(Stdio::null()).stdout(Stdio::piped()).stderr(Stdio::piped()).spawn().map_err(|e| e.to_string())?;
    let mut errors = run.stderr.take().ok_or("no output")?;
    let read = thread::spawn(move || { let mut t = String::new(); let _ = errors.read_to_string(&mut t); t });
    let mut wrong = String::new();
    for l in BufReader::new(run.stdout.take().ok_or("no output")?).lines().map_while(Result::ok) {
        let mut p = l.splitn(4, ':');
        match (p.next(), p.next(), p.next(), p.next()) {
            (Some(k @ ("dlstatus" | "pmstatus")), _, Some(n), Some(text)) => tell(n.parse::<f64>().unwrap_or(0.0) / 200.0 + if k == "pmstatus" { 0.5 } else { 0.0 }, text.trim()),
            (Some("pmerror"), _, _, Some(text)) => wrong = text.trim().to_owned(),
            _ => {}
        }
    }
    let code = run.wait().map_err(|e| e.to_string())?.code();
    let errors = read.join().unwrap_or_default();
    match code {
        Some(0) => Ok(()),
        Some(126 | 127) => Err(String::new()), // no password
        _ => Err(if wrong.is_empty() { errors.lines().find_map(|l| l.strip_prefix("E: ")).unwrap_or("It didn't work").to_owned() } else { wrong }),
    }
}
/// What must never go because an app does
const KEEP: &[&str] = &["sddm", "network-manager", "pipewire", "wireplumber", "gnome-keyring", "libpam-gnome-keyring", "xwayland", "hyprland", "quickshell", "linux-image", "linux-generic", "ubuntu-minimal", "systemd", "kwallet6", "kwalletmanager", "libpam-kwallet", "apt", "dpkg", "sudo"];
fn plan(how: &str, name: &str) -> (Vec<String>, Vec<String>, String) {
    let text = said("apt-get", &["-s", "-o", "Debug::NoLocking=1", if how == "del" { "remove" } else { "install" }, "--", name]);
    let get = |k: &str| text.lines().filter_map(|l| l.strip_prefix(k)).filter_map(|l| l.split_whitespace().next()).map(str::to_owned).collect::<Vec<_>>();
    let gone = get("Remv ");
    let kept = gone.iter().find(|g| KEEP.iter().any(|k| *g == k || g.starts_with(&format!("{k}-")) || g.starts_with(&format!("{k}5")))).cloned().unwrap_or_default();
    (get("Inst "), gone, kept)
}
fn add_image(path: &str) -> Res<()> {
    let file = fs::canonicalize(path).map_err(|e| e.to_string())?;
    tell(0.1, "Reading");
    let (i, entry, _at) = unpack(&file)?;
    let old = images().into_iter().find(|o| !o.launcher.is_empty() && o.name == i.name && o.file != file);
    fs::create_dir_all(folder()).map_err(|e| e.to_string())?;
    let mut to = file.clone();
    if !file.starts_with(folder()) {
        tell(0.4, "Moving");
        to = folder().join(file.file_name().ok_or("no name")?);
        if to.exists() { return Err(format!("{} is in AppImages already", to.file_name().unwrap_or_default().to_string_lossy())) }
        // On another drive it is copied, and the one here goes last.
        if fs::rename(&file, &to).is_err() {
            let part = to.with_extension("part");
            fs::copy(&file, &part).and_then(|_| fs::rename(&part, &to)).map_err(|e| { let _ = fs::remove_file(&part); e.to_string() })?;
            let _ = fs::remove_file(&file);
        }
    }
    fs::set_permissions(&to, fs::Permissions::from_mode(0o755)).map_err(|e| e.to_string())?;
    tell(0.8, "Adding to the launcher");
    enter(&Image { file: to, ..i }, &entry)?;
    if let Some(o) = old { let _ = Command::new(home().join(".local/bin/desk-fm")).arg("trash").stdin(Stdio::piped()).stdout(Stdio::null()).spawn().and_then(|mut c| { if let Some(mut s) = c.stdin.take() { let _ = s.write_all(&[o.file.to_string_lossy().as_bytes(), b"\0\0"].concat()); } c.wait() }); }
    Ok(())
}
/// Where the picture of an AppImage is kept that isn't in the launcher
fn face(file: &Path) -> PathBuf {
    within("XDG_DATA_HOME", ".local/share").join(format!("icons/desk-appimage/loose-{}.png", slug(&file.file_stem().unwrap_or_default().to_string_lossy())))
}
/// The pictures of AppImages that lie around, each taken out once
fn faces(files: &[&str]) {
    for f in files.iter().map(Path::new).filter(|f| is_image(f)) {
        let (at, none) = (face(f), face(f).with_extension("none"));
        let when = |p: &Path| fs::metadata(p).and_then(|m| m.modified()).ok();
        if when(&at).or(when(&none)).is_none_or(|t| when(f).is_some_and(|n| n > t)) {
            let _ = at.parent().map(fs::create_dir_all);
            let got = unpack(f).ok().and_then(|(i, _, _at)| fs::read(i.icon).ok()).filter(|d| !d.is_empty());
            // Qt goes by what is in it, not by its name.
            let _ = match got { Some(d) => fs::write(&at, d), None => { let _ = fs::remove_file(&at); fs::write(&none, "") } };
        }
        if at.is_file() { println!("{}\t{}", f.display(), at.display()) }
    }
}
/// Its entry in the launcher, with only what is known to be harmless out of its own
fn enter(i: &Image, entry: &str) -> Res<()> {
    let name = slug(&i.name);
    let icons = within("XDG_DATA_HOME", ".local/share").join("icons/desk-appimage");
    let mut icon = String::new();
    if !i.icon.is_empty() {
        let _ = fs::create_dir_all(&icons);
        let first = fs::read(&i.icon).unwrap_or_default();
        let to = icons.join(format!("{name}.{}", if first.starts_with(b"\x89PNG") { "png" } else { "svg" }));
        if fs::write(&to, first).is_ok() { icon = to.to_string_lossy().into_owned() }
    }
    let clean = |t: &str| t.chars().filter(|c| !c.is_control()).collect::<String>();
    let mut text = format!("[Desktop Entry]\nType=Application\nName={}\nComment={}\nIcon={icon}\nExec=\"{}\" \"{}\" %f\nCategories={}\nX-Desk-AppImage={}\nX-Desk-Version={}\n", clean(&i.name), clean(&i.text), home().join(".local/bin/open-file").display(), i.file.to_string_lossy().replace('\\', r"\\\\").replace('"', "\\\"").replace('%', "%%").replace('$', r"\\$").replace('`', r"\\`"), clean(&value(entry, "Categories")), i.file.display(), clean(&i.version));
    for key in ["StartupWMClass", "MimeType", "Keywords"] {
        let v = clean(&value(entry, key));
        if !v.is_empty() { text.push_str(&format!("{key}={v}\n")) }
    }
    fs::create_dir_all(entries()).and_then(|()| fs::write(entries().join(format!("appimage-{name}.desktop")), text)).map_err(|e| e.to_string())
}

// ---- newer AppImages

fn curl(args: &[&str]) -> Res<Vec<u8>> {
    let out = Command::new("curl").args(["-q", "-fsSL", "--proto", "=https", "--proto-redir", "=https", "--max-time", "30", "-A", "desk-store"]).args(args).stdin(Stdio::null()).stderr(Stdio::null()).output().map_err(|e| e.to_string())?;
    if out.status.success() { Ok(out.stdout) } else { Err("The server can't be reached".into()) }
}
struct Newer {
    url: String,
    sha1: String,
    size: u64,
    file: String,
}
fn like(pattern: &str, name: &str) -> bool {
    let mut parts = pattern.split('*');
    let Some(mut rest) = name.strip_prefix(parts.next().unwrap_or("")) else { return false };
    let all: Vec<&str> = parts.collect();
    for (i, p) in all.iter().enumerate() {
        if i + 1 == all.len() { return rest.ends_with(p) }
        match rest.find(p) { Some(at) => rest = &rest[at + p.len()..], None => return false }
    }
    rest.is_empty()
}
/// Its maker wrote into it where new versions are: the address of a .zsync file, or a release on GitHub that has one. Such a file
/// starts with the name, the size and the checksum of the newest.
fn newest_of(from: &str) -> Res<Option<Newer>> {
    let ok = |t: &str| !t.is_empty() && t.chars().all(|c| c.is_ascii_alphanumeric() || "-_.".contains(c));
    let url = match from.split('|').collect::<Vec<_>>()[..] {
        ["zsync", url] if url.starts_with("https://") => url.to_owned(),
        ["gh-releases-zsync", owner, repo, tag, pattern] if ok(owner) && ok(repo) && ok(tag) => {
            let at = if tag.starts_with("latest") { "latest".to_owned() } else { format!("tags/{tag}") };
            let json = curl(&["-H", "Accept: application/vnd.github+json", &format!("https://api.github.com/repos/{owner}/{repo}/releases/{at}")])?;
            let mut jq = Command::new("jq").args(["-r", ".assets[]|[.name,.browser_download_url]|@tsv"]).stdin(Stdio::piped()).stdout(Stdio::piped()).spawn().map_err(|e| e.to_string())?;
            let _ = jq.stdin.take().map(|mut s| s.write_all(&json));
            let out = jq.wait_with_output().map_err(|e| e.to_string())?;
            let text = String::from_utf8_lossy(&out.stdout).into_owned();
            text.lines().filter_map(|l| l.split_once('\t')).find(|(n, _)| like(pattern, n)).map(|(_, u)| u.to_owned()).ok_or("The newest release has no update file")?
        }
        _ => return Ok(None),
    };
    let head = curl(&["-r", "0-4095", &url])?;
    let text = String::from_utf8_lossy(&head[..head.windows(2).position(|w| w == b"\n\n").unwrap_or(head.len().min(4096))]).into_owned();
    let get = |k: &str| text.lines().find_map(|l| l.strip_prefix(k)).unwrap_or("").trim().to_owned();
    let (sha1, file, to) = (get("SHA-1:").to_lowercase(), get("Filename:"), get("URL:"));
    if sha1.len() != 40 || to.is_empty() { return Err("The update file can't be read".into()) }
    let to = if to.starts_with("https://") { to } else if to.contains("://") { return Err("The update isn't on a secure address".into()) } else { format!("{}/{to}", url.rsplit_once('/').map_or("", |u| u.0)) };
    Ok(Some(Newer { url: to, sha1, size: get("Length:").parse().unwrap_or(0), file }))
}
fn sum(file: &Path) -> String {
    said("sha1sum", &["-b", "--", &file.to_string_lossy()]).trim_start_matches('\\').split(' ').next().unwrap_or("").to_owned()
}
fn fresh(only: Option<&str>) {
    let all: Vec<Image> = images().into_iter().filter(|i| only.is_none_or(|o| i.file == Path::new(o))).collect();
    let out: Vec<String> = thread::scope(|s| {
        let work: Vec<_> = all.iter().map(|i| s.spawn(move || {
            let from = sections(&i.file).map(|s| s.1).unwrap_or_default();
            let (state, version, size, why) = match newest_of(&from) {
                Ok(None) => ("none", String::new(), 0, String::new()),
                Ok(Some(n)) if n.sha1 == sum(&i.file) => ("current", String::new(), 0, String::new()),
                Ok(Some(n)) => ("newer", guess(Path::new(&n.file)).1, n.size, String::new()),
                Err(e) => ("failed", String::new(), 0, e),
            };
            format!(r#"{{"file":{},"name":{},"state":"{state}","version":{},"size":{size},"why":{}}}"#, quoted(&i.file.to_string_lossy()), quoted(&i.name), quoted(&version), quoted(&why))
        })).collect();
        work.into_iter().filter_map(|w| w.join().ok()).collect()
    });
    println!("{}", list(out));
}
fn renew(path: &str) -> Res<()> {
    let file = PathBuf::from(path);
    let i = images().into_iter().find(|i| i.file == file).ok_or("This AppImage isn't installed")?;
    let new = newest_of(&sections(&file).map(|s| s.1).unwrap_or_default())?.ok_or("It doesn't say where updates are")?;
    if new.sha1 == sum(&file) { return Ok(()) }
    let part = file.with_file_name(format!(".new-{}-{}", std::process::id(), slug(&i.name)));
    let done = (|| -> Res<()> {
        let mut run = Command::new("curl").args(["-q", "-fsSL", "--proto", "=https", "--proto-redir", "=https", "--speed-time", "60", "--speed-limit", "1", "-A", "desk-store", "-o"]).arg(&part).arg(&new.url).stdin(Stdio::null()).stderr(Stdio::null()).spawn().map_err(|e| e.to_string())?;
        loop {
            if let Some(s) = run.try_wait().map_err(|e| e.to_string())? {
                if !s.success() { return Err("The download failed".into()) }
                break;
            }
            thread::sleep(std::time::Duration::from_millis(250));
            tell(fs::metadata(&part).map_or(0.0, |m| m.len() as f64) / new.size.max(1) as f64 * 0.95, "Downloading");
        }
        tell(0.97, "Checking");
        if new.size > 0 && fs::metadata(&part).map_or(0, |m| m.len()) != new.size || sum(&part) != new.sha1 { return Err("The checksum is wrong, so the old version stays".into()) }
        if !is_image(&part) { return Err("What came isn't an AppImage, so the old version stays".into()) }
        fs::set_permissions(&part, fs::Permissions::from_mode(0o755)).map_err(|e| e.to_string())?;
        let (fresh, entry, _at) = unpack(&part)?;
        // It keeps its place, so what starts it goes on working. Only a version in its name follows.
        let old = file.file_name().unwrap_or_default().to_string_lossy().into_owned();
        let version = guess(Path::new(&new.file)).1;
        let to = file.with_file_name(if i.version.is_empty() || version.is_empty() { old } else { old.replace(&i.version, &version) });
        if to != file && to.exists() { return Err(format!("{} is there already", to.display())) }
        fs::rename(&part, &to).map_err(|e| e.to_string())?;
        if to != file { fs::remove_file(&file).map_err(|e| e.to_string())? }
        if !i.launcher.is_empty() { enter(&Image { file: to, name: i.name.clone(), version, ..fresh }, &entry)? }
        Ok(())
    })();
    if done.is_err() { let _ = fs::remove_file(&part); }
    done
}

fn main() {
    let args: Vec<String> = env::args().skip(1).collect();
    let args: Vec<&str> = args.iter().map(String::as_str).collect();
    // A name is never taken for an option.
    if args.iter().skip(1).any(|a| a.starts_with('-')) { exit(2) }
    let done = match args[..] {
        ["find", words] => { find(words); Ok(()) }
        ["kind", name] => { kind(name); Ok(()) }
        ["front"] => { front(); Ok(()) }
        ["about", what, id] => { about(what, id); Ok(()) }
        ["have"] => { installed(); Ok(()) }
        ["look", file] => look(file),
        ["faces", ref files @ ..] => { faces(files); Ok(()) }
        ["fresh"] => { fresh(None); Ok(()) }
        ["fresh", file] => { fresh(Some(file)); Ok(()) }
        ["renew", file] => renew(file),
        ["plan", how @ ("add" | "del"), "apt" | "deb", name] => {
            let (add, gone, kept) = plan(how, name);
            println!(r#"{{"add":{},"gone":{},"kept":{}}}"#, list(add.iter().map(|t| quoted(t))), list(gone.iter().map(|t| quoted(t))), quoted(&kept));
            Ok(())
        }
        ["add", "flatpak", id] => watch("flatpak", &["install", "--user", "-y", "flathub", id]),
        ["add", "bundle" | "ref", file] => watch("flatpak", &["install", "--user", "-y", file]),
        ["del", "flatpak", id] => watch("flatpak", &["uninstall", "-y", id]),
        ["add", what @ ("apt" | "deb"), name] => {
            let name = if what == "deb" { fs::canonicalize(name).map(|p| p.to_string_lossy().into_owned()).unwrap_or_default() } else { name.to_owned() };
            let (_, _, kept) = plan("add", &name);
            if name.is_empty() { Err("The file is gone".into()) } else if kept.is_empty() { apt(&["install", "--", &name]) } else { Err(format!("It would remove {kept}, which this desktop needs")) }
        }
        ["del", "apt", name] => {
            let (_, _, kept) = plan("del", name);
            if kept.is_empty() { apt(&["remove", "--", name]) } else { Err(format!("It would remove {kept}, which this desktop needs")) }
        }
        ["add", "image", file] => add_image(file),
        // Only the entry and its picture. The AppImage itself goes to the trash, from the shell.
        ["del", "image", file] => {
            for i in images().iter().filter(|i| i.file == Path::new(file) && !i.launcher.is_empty()) {
                let _ = fs::remove_file(&i.launcher);
                if Path::new(&i.icon).parent().is_some_and(|p| p.ends_with("icons/desk-appimage")) { let _ = fs::remove_file(&i.icon); }
            }
            Ok(())
        }
        _ => { eprintln!("desk-store find WORDS | kind KIND | front | about WHAT ID | have | look FILE | plan add|del WHAT NAME | add|del WHAT NAME | fresh | renew FILE"); exit(2) }
    };
    if let Err(e) = done {
        println!(r#"{{"error":{}}}"#, quoted(&e));
        exit(1);
    }
}
