"""Makes the Dots icon theme: installed apps redrawn as dots, plus folders and files drawn here.

    ~/.config/quickshell/icons/make            all icons
Run it again after installing an app.
"""
import bisect
import configparser
import glob
import os
import shutil
import sys
from pathlib import Path

os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
from PySide6.QtCore import QSize, Qt
from PySide6.QtGui import QGuiApplication, QIcon, QImage

OUT = Path.home() / ".local/share/icons/Dots"
WHITE, RED, TILE = "#f4f4f2", "#f2383c", "#171717"
GRID = 19


def svg(dots, tile):
    body = f'<rect x="2" y="2" width="60" height="60" rx="19" fill="{TILE}"/>' if tile else ""
    body += "".join(f'<circle cx="{x:.2f}" cy="{y:.2f}" r="{r:.2f}" fill="{c}"/>' for x, y, r, c in dots)
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">{body}</svg>\n'


# ---- apps

def app(image):
    """Brightness becomes the size of a dot. On an icon with a background, what counts is the difference to it."""
    image = image.convertToFormat(QImage.Format.Format_RGBA8888)
    w, h = image.width(), image.height()
    px = [[image.pixelColor(x, y).getRgbF() for x in range(w)] for y in range(h)]
    solid = [(x, y) for y in range(h) for x in range(w) if px[y][x][3] > 0.5]
    if not solid:
        return None
    x0, x1 = min(p[0] for p in solid), max(p[0] for p in solid) + 1
    y0, y1 = min(p[1] for p in solid), max(p[1] for p in solid) + 1
    side = max(x1 - x0, y1 - y0)
    x0, y0 = (x0 + x1 - side) / 2, (y0 + y1 - side) / 2

    def cell(i, j):
        found = []
        for a in range(3):
            for b in range(3):
                x, y = int(x0 + (i + (a + .5) / 3) * side / GRID), int(y0 + (j + (b + .5) / 3) * side / GRID)
                found.append(px[y][x] if 0 <= x < w and 0 <= y < h else (0, 0, 0, 0))
        alpha = sum(c[3] for c in found) / 9
        return tuple(sum(c[k] * c[3] for c in found) / 9 / max(alpha, 1e-6) for k in range(3)) + (alpha,)

    cells = [[cell(i, j) for i in range(GRID)] for j in range(GRID)]
    # A ring a little inside the edge: if it is filled, the icon has a background.
    ring = [cells[j][i] for j in range(GRID) for i in range(GRID) if 0.80 < ((i - GRID // 2) ** 2 + (j - GRID // 2) ** 2) ** .5 / (GRID / 2) < 0.93]
    filled = [c for c in ring if c[3] > 0.7]
    luma = lambda c: 0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2]
    backed = len(filled) > 0.85 * len(ring)
    if backed:
        middle = sorted(filled, key=luma)[len(filled) // 2]
        near = lambda c: sum((c[k] - middle[k]) ** 2 for k in range(3)) ** .5
        backed = sum(near(c) < 0.25 for c in filled) > 0.8 * len(filled)  # several colors are the logo itself
    if backed:
        values = [[near(c) * c[3] for c in row] for row in cells]
        top = sorted(v for row in values for v in row)[int(GRID * GRID * 0.97)] or 1
        values = [[min(1, v / top) for v in row] for row in values]
    else:
        # The brightest quarter gets full dots and the darkest nearly none, however close they are.
        shades = sorted(luma(c) for row in cells for c in row if c[3] > 0.6) or [1]
        flat = shades[-1] - shades[0] < 0.08
        rank = lambda c: 1 if flat else bisect.bisect_left(shades, luma(c)) / len(shades)
        values = [[(0.1 + 0.9 * rank(c) ** 1.3) * c[3] for c in row] for row in cells]
    pitch = 44 / GRID
    dots = []
    for j, row in enumerate(values):
        for i, v in enumerate(row):
            if v > 0.14:
                dots.append((10 + (i + .5) * pitch, 10 + (j + .5) * pitch, pitch * (0.13 + 0.35 * v), WHITE))
    return dots


# ---- folders and files: x is a white dot, o a red one

MARK = {
    "": [], "down": ["..o..", "..o..", "o.o.o", ".ooo.", "..o.."], "text": ["ooooo", ".....", "ooooo", ".....", "ooo.."],
    "picture": ["....o", ".o...", "ooo.o", "ooooo", "ooooo"], "music": ["..ooo", "..o.o", "..o.o", "ooo..", "oo..."],
    "film": ["o....", "ooo..", "ooooo", "ooo..", "o...."], "home": ["..o..", ".ooo.", "ooooo", ".o.o.", ".o.o."],
    "screen": ["ooooo", "o...o", "ooooo", "..o..", ".ooo."], "code": [".o.o.", "o...o", "o...o", "o...o", ".o.o."],
    "zip": ["..o..", ".o...", "..o..", ".o...", ".ooo."], "share": ["o...o", ".o.o.", "..o..", ".o.o.", "o...o"],
    "star": ["..o..", "ooooo", ".ooo.", ".o.o.", "o...o"], "pdf": ["oooo.", "o...o", "oooo.", "o....", "o...."],
    "gear": ["o.o.o", ".ooo.", "oo.oo", ".ooo.", "o.o.o"], "run": ["oo...", "..o..", "...o.", "..o..", "oo.oo"],
    "table": ["ooooo", "o.o.o", "ooooo", "o.o.o", "ooooo"], "lock": [".ooo.", ".o.o.", "ooooo", "oo.oo", "ooooo"], "font": ["..o..", ".o.o.", ".ooo.", "o...o", "o...o"],
}


def draw(rows, mark="", at=(0, 0)):
    rows = [list(r) for r in rows]
    for j, line in enumerate(MARK[mark]):
        for i, c in enumerate(line):
            if c == "o":
                rows[at[1] + j][at[0] + i] = "o"
    wide, tall = max(map(len, rows)), len(rows)
    pitch = min(58 / wide, 58 / tall, 4)
    left, up = 32 - wide * pitch / 2, 32 - tall * pitch / 2
    return [(left + (i + .5) * pitch, up + (j + .5) * pitch, pitch * 0.41, RED if c == "o" else WHITE) for j, r in enumerate(rows) for i, c in enumerate(r) if c in "xo"]


FOLDER = [".xxxxx.........", "xxxxxxx........", "xxxxxxxxxxxxxx.", *["xxxxxxxxxxxxxxx"] * 8, ".xxxxxxxxxxxxx."]


def folder(mark):
    rows = [list(r) for r in FOLDER]
    if mark:  # room around the symbol, so it can be read
        for j in range(3, 10):
            for i in range(4, 11):
                rows[j][i] = "."
    return draw(rows, mark, (5, 4))


def page(mark):
    rows = ["xxxxxxxx...", "x......xx..", "x......xxx.", "x......xxxx", *["x.........x"] * 9, "xxxxxxxxxxx"]
    return draw(rows, mark, (3, 6))


PLACES = {
    "folder inode-directory folder-open folder-visiting folder-drag-accept": "", "folder-download folder-downloads": "down", "folder-documents": "text", "folder-pictures folder-image": "picture",
    "folder-music folder-sound": "music", "folder-videos folder-video": "film", "user-home folder-home gohome": "home", "user-desktop folder-desktop": "screen", "folder-development folder-code folder-git folder-github": "code",
    "folder-publicshare folder-remote network-workgroup": "share", "folder-templates": "table", "folder-saved-search folder-recent folder-favorites user-bookmarks": "star",
}
FILES = {
    "text-x-generic text-plain unknown application-octet-stream application-x-zerosize inode-x-generic empty text-markdown text-x-readme": "text", "image-x-generic image-png image-jpeg image-svg+xml image-webp image-gif": "picture", "audio-x-generic audio-mpeg audio-flac audio-x-wav": "music",
    "video-x-generic video-mp4 video-x-matroska video-webm": "film", "package-x-generic application-zip application-x-tar application-x-compressed-tar application-x-7z-compressed application-vnd.rar application-gzip application-x-deb application-vnd.debian.binary-package": "zip",
    "application-pdf": "pdf", "text-x-script text-x-python text-x-csrc text-x-c++src text-x-chdr text-html text-css application-json application-xml text-x-qml text-x-java text-rust text-x-lua application-javascript text-javascript application-x-yaml": "code",
    "application-x-shellscript application-x-executable application-x-sharedlib application-x-desktop": "run", "x-office-spreadsheet text-csv application-vnd.ms-excel application-vnd.openxmlformats-officedocument.spreadsheetml.sheet": "table",
    "x-office-document application-msword application-vnd.openxmlformats-officedocument.wordprocessingml.document": "text", "x-office-presentation application-vnd.openxmlformats-officedocument.presentationml.presentation": "screen",
    "application-pgp-encrypted application-pgp-keys application-x-x509-ca-cert": "lock", "font-x-generic font-ttf font-otf": "font", "application-x-cd-image application-x-iso9660-image": "gear",
}
TRASH = ["....xxxxx....", "xxxxxxxxxxxxx", ".............", ".xxxxxxxxxxx.", ".x.x.x.x.x.x.", ".x.x.x.x.x.x.", ".x.x.x.x.x.x.", ".x.x.x.x.x.x.", ".x.x.x.x.x.x.", ".x.x.x.x.x.x.", ".xxxxxxxxxxx."]
FULL = ["..o..o..oo...", "....xxxxx....", "xxxxxxxxxxxxx", ".............", *TRASH[3:]]
DISK = [".xxxxxxxxxxxxx.", "xxxxxxxxxxxxxxx", "xxxxxxxxxxxxxxx", "xxxxxxxxxxxxxxx", "...............", "xxxxxxxxxxxxxxx", "x.............x", "x.xxxx......o.x", "x.............x", ".xxxxxxxxxxxxx."]
STICK = ["..xxxxx..", "..x.x.x..", "..xxxxx..", ".........", "xxxxxxxxx", "x.......x", "x...o...x", "x..ooo..x", "x...o...x", "x...o...x", "x.......x", "xxxxxxxxx"]
SCREEN = ["xxxxxxxxxxxxxxx", "x.............x", *["x.............x"] * 6, "xxxxxxxxxxxxxxx", "......xxx......", "......xxx......", "....xxxxxxx...."]
GLOBE = ["....xxxxx....", "..xx..x..xx..", ".x...x.x...x.", ".x..x...x..x.", "x...x...x...x", "xxxxxxxxxxxxx", "x...x...x...x", "xxxxxxxxxxxxx", "x...x...x...x", ".x..x...x..x.", ".x...x.x...x.", "..xx..x..xx..", "....xxxxx...."]
DEVICES = {"user-trash": TRASH, "user-trash-full": FULL, "drive-harddisk drive-harddisk-system drive-multidisk": DISK, "drive-removable-media drive-removable-media-usb media-removable media-flash": STICK, "computer video-display": SCREEN, "network-server folder-network": GLOBE}


def write(where, names, dots, tile=False):
    first, *more = names.split()
    path = OUT / "scalable" / where / f"{first}.svg"
    path.write_text(svg(dots, tile))
    for name in more:
        (path.parent / f"{name}.svg").unlink(missing_ok=True)
        (path.parent / f"{name}.svg").symlink_to(path.name)


def main():
    QGuiApplication(sys.argv)
    base = os.environ.get("BASE", "Papirus-Dark")
    QIcon.setThemeSearchPaths([str(Path.home() / ".local/share/icons"), "/usr/local/share/icons", "/usr/share/icons", "/usr/share/pixmaps", str(Path.home() / ".local/share/flatpak/exports/share/icons"), "/var/lib/flatpak/exports/share/icons"])
    QIcon.setThemeName(base)
    shutil.rmtree(OUT / "scalable", ignore_errors=True)
    for part in ("apps", "places", "mimetypes", "devices"):
        (OUT / "scalable" / part).mkdir(parents=True, exist_ok=True)
    (OUT / "index.theme").write_text(f"[Icon Theme]\nName=Dots\nComment=Black tiles and white dots\nInherits={base},Adwaita,hicolor\nDirectories=" + ",".join(f"scalable/{p}" for p in ("apps", "places", "mimetypes", "devices")) + "\n"
        + "".join(f"\n[scalable/{p}]\nSize=64\nMinSize=8\nMaxSize=512\nType=Scalable\nContext={c}\n" for p, c in (("apps", "Applications"), ("places", "Places"), ("mimetypes", "MimeTypes"), ("devices", "Devices"))))
    for group, make in ((PLACES, folder), (FILES, page)):
        for names, mark in group.items():
            write("places" if group is PLACES else "mimetypes", names, make(mark))
    for names, rows in DEVICES.items():
        write("devices", names, draw(rows))
        write("places", names, draw(rows))

    done, failed = {}, []
    folders = [Path.home() / ".local/share/applications", Path("/usr/local/share/applications"), Path("/usr/share/applications"), Path.home() / ".local/share/flatpak/exports/share/applications", Path("/var/lib/flatpak/exports/share/applications")]
    for file in (f for d in folders if d.is_dir() for f in sorted(d.glob("*.desktop"))):
        entry = configparser.ConfigParser(interpolation=None, strict=False)
        try:
            entry.read(file, encoding="utf-8")
            name = entry["Desktop Entry"].get("Icon", "")
        except (configparser.Error, KeyError, UnicodeDecodeError):
            continue
        if not name or name.startswith("/") or name in done:
            continue
        # The app's own icon first: other themes redraw them flat, with less to see.
        image = QImage()
        for theme in ("hicolor", base):
            QIcon.setThemeName(theme)
            if QIcon.hasThemeIcon(name):
                image = QIcon.fromTheme(name).pixmap(QSize(128, 128)).toImage()
                break
        # Some apps only put a picture in this older place, which isn't part of any theme.
        for file in () if not image.isNull() else sorted(Path("/usr/share/pixmaps").glob(glob.escape(name) + ".*")):
            image = QImage(str(file))
            if not image.isNull():
                break
        dots = None if image.isNull() else app(image)
        if dots:
            done[name] = write("apps", name, dots, True)
        else:
            failed.append(name)
    print(f"{len(done)} apps, {len(list(OUT.rglob('*.svg'))) - len(done)} others. No picture found for: {' '.join(sorted(set(failed))) or 'none'}")


if __name__ == "__main__":
    main()
