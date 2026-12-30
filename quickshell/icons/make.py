"""Makes the Dots icon theme: installed apps as round boards of dots, drawn by hand in glyphs.txt or made out of their icons, plus folders and files drawn here, and the shell's own lines
(Icons.qml) for the buttons of GTK apps. theme/apply gives folders and files the colors from Settings.

    ~/.config/quickshell/icons/make            all icons
Run it again after installing an app.
"""
import bisect
import configparser
import glob
import json
import math
import os
import re
import shutil
import sys
from pathlib import Path

os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
from PySide6.QtCore import QRectF, QSize, Qt
from PySide6.QtGui import QColor, QGuiApplication, QIcon, QImage, QPainter, QPainterPath, QPainterPathStroker

OUT = Path(os.environ.get("DOTS_OUT") or Path.home() / ".local/share/icons/Dots")
WHITE, RED, TILE = "#f4f4f2", "#f2383c", "#171717"
GRID = 19        # dots across the finer ones
BOARD = 15       # dots across the round board of an app


def svg(dots, tile):
    body = f'<rect x="2" y="2" width="60" height="60" rx="19" fill="{TILE}"/>' if tile else ""
    for name, color in ("ink", WHITE), ("tint", RED):
        some = "".join(f'<circle cx="{x:.2f}" cy="{y:.2f}" r="{r:.2f}"/>' for x, y, r, c in dots if c == color)
        body += f'<g id="{name}" fill="{color}">{some}</g>' if some else ""
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">{body}</svg>\n'


# ---- apps

def board(rows):
    """An app as a round board of dots, of which some are on: glyphs.txt says which. The others can just be seen."""
    pitch, edge = 60 / BOARD, (BOARD - len(rows)) // 2
    groups = {".": [], "+": [], "#": [], "o": []}
    for j in range(BOARD):
        for i in range(BOARD):
            if math.hypot(i - BOARD // 2, j - BOARD // 2) > BOARD / 2:
                continue
            y, x = j - edge, i - edge
            c = rows[y][x] if 0 <= y < len(rows) and 0 <= x < len(rows[y]) else "."
            groups[c].append(f'<circle cx="{2 + (i + .5) * pitch:.2f}" cy="{2 + (j + .5) * pitch:.2f}" r="{pitch * (0.3 if c == "." else 0.45):.2f}"/>')
    look = {".": f'fill="{WHITE}" opacity=".11"', "+": f'fill="{WHITE}" opacity=".42"', "#": f'id="ink" fill="{WHITE}"', "o": f'id="tint" fill="{RED}"'}
    return '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64"><circle cx="32" cy="32" r="31.5" fill="#0c0c0c"/>' + "".join(f"<g {look[c]}>{''.join(some)}</g>" for c, some in groups.items() if some) + "</svg>\n"


def glyphs():
    """name -> its rows"""
    out = {}
    for part in (Path(__file__).resolve().parent / "glyphs.txt").read_text().split("\n\n")[1:]:
        names, *rows = part.strip().split("\n")
        if len(rows) != 11 or any(len(r) != 11 for r in rows):
            sys.exit(f"glyphs.txt: {names} isn't 11 by 11")
        out |= dict.fromkeys(names.split(), rows)
    return out


def reduced(image):
    """An app without a drawing of its own: its icon on the same board, with dots that are on, half on or off."""
    dots = app(image, 11)
    if not dots:
        return None
    pitch, rows = 44 / 11, [["."] * 11 for _ in range(11)]
    for x, y, r, _ in dots:
        v = (r / pitch - 0.13) / 0.35
        rows[int((y - 10) / pitch)][int((x - 10) / pitch)] = "#" if v > 0.62 else "+" if v > 0.3 else "."
    return ["".join(row) for row in rows]


def app(image, n=GRID):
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
                x, y = int(x0 + (i + (a + .5) / 3) * side / n), int(y0 + (j + (b + .5) / 3) * side / n)
                found.append(px[y][x] if 0 <= x < w and 0 <= y < h else (0, 0, 0, 0))
        alpha = sum(c[3] for c in found) / 9
        return tuple(sum(c[k] * c[3] for c in found) / 9 / max(alpha, 1e-6) for k in range(3)) + (alpha,)

    cells = [[cell(i, j) for i in range(n)] for j in range(n)]
    # A ring a little inside the edge: if it is filled, the icon has a background.
    ring = [cells[j][i] for j in range(n) for i in range(n) if 0.80 < ((i - n // 2) ** 2 + (j - n // 2) ** 2) ** .5 / (n / 2) < 0.93]
    filled = [c for c in ring if c[3] > 0.7]
    luma = lambda c: 0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2]
    backed = len(filled) > 0.85 * len(ring)
    if backed:
        middle = sorted(filled, key=luma)[len(filled) // 2]
        near = lambda c: sum((c[k] - middle[k]) ** 2 for k in range(3)) ** .5
        backed = sum(near(c) < 0.25 for c in filled) > 0.8 * len(filled)  # several colors are the logo itself
    if backed:
        values = [[near(c) * c[3] for c in row] for row in cells]
        top = sorted(v for row in values for v in row)[int(n * n * 0.97)] or 1
        values = [[min(1, v / top) for v in row] for row in values]
    else:
        # The brightest quarter gets full dots and the darkest nearly none, however close they are.
        shades = sorted(luma(c) for row in cells for c in row if c[3] > 0.6) or [1]
        flat = shades[-1] - shades[0] < 0.08
        rank = lambda c: 1 if flat else bisect.bisect_left(shades, luma(c)) / len(shades)
        values = [[(0.1 + 0.9 * rank(c) ** 1.3) * c[3] for c in row] for row in cells]
    pitch = 44 / n
    dots = []
    for j, row in enumerate(values):
        for i, v in enumerate(row):
            if v > 0.14:
                dots.append((10 + (i + .5) * pitch, 10 + (j + .5) * pitch, pitch * (0.13 + 0.35 * v), WHITE))
    return dots


def color(image):
    """The app's own icon, for those who like it better: quickshell/services/Apps.qml, iconStyle."""
    return image.convertToFormat(QImage.Format.Format_ARGB32).scaled(128, 128, Qt.AspectRatioMode.KeepAspectRatio, Qt.TransformationMode.SmoothTransformation)


def mono(image):
    """The same drawing without its colors, on the tile: a much finer board of dots, so close that they are a picture."""
    n = 60
    dots = app(image, n)
    out = QImage(128, 128, QImage.Format.Format_ARGB32_Premultiplied)
    out.fill(Qt.GlobalColor.transparent)
    p = QPainter(out)
    p.setRenderHints(QPainter.RenderHint.Antialiasing | QPainter.RenderHint.SmoothPixmapTransform)
    p.setPen(Qt.PenStyle.NoPen)
    p.setBrush(QColor(TILE))
    p.drawRoundedRect(QRectF(4, 4, 120, 120), 38, 38)
    small = QImage(n, n, QImage.Format.Format_ARGB32_Premultiplied)
    small.fill(Qt.GlobalColor.transparent)
    pitch = 44 / n
    for x, y, r, _ in dots:
        small.setPixelColor(int((x - 10) / pitch), int((y - 10) / pitch), QColor(244, 244, 242, round(255 * max(0, min(1, (r / pitch - 0.13) / 0.35)))))
    p.drawImage(QRectF(26, 26, 76, 76), small)
    p.end()
    return out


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


# ---- buttons: GTK gives icons that end in -symbolic the color of the text next to them, but only fills. So lines become shapes.

LINES = {
    "home": "M3.2 9.6L10 3.6L16.8 9.6M5 8.2V16.5H15V8.2M8.4 16.5V12H11.6V16.5", "dual": "M3 4.5H17V15.5H3ZM10 4.5V15.5",
    "columns": "M3.5 5.5H8M3.5 10H8M3.5 14.5H8M12 5.5H16.5M12 10H16.5M12 14.5H16.5", "rows": "M3.5 5.5H3.6M7 5.5H16.5M3.5 10H3.6M7 10H16.5M3.5 14.5H3.6M7 14.5H16.5",
    "copy": "M7 7H16.5V16.5H7ZM13 7V3.5H3.5V13H7", "heart": "M4 4H16V17L10 13L4 17Z", "question": "M3 10A7 7 0 1 0 17 10A7 7 0 1 0 3 10M8 8.2A2 2 0 1 1 10.8 10.1C10.2 10.4 10 10.8 10 11.4M10 13.7H10.1",
    "warning": "M10 3.5L17.5 16.5H2.5ZM10 8.4V12M10 14.1H10.1", "error": "M3 10A7 7 0 1 0 17 10A7 7 0 1 0 3 10M10 6.4V10.8M10 13.6H10.1", "clear": "M7.5 5H17V15H7.5L3 10ZM10 8L14 12M14 8L10 12", "link": "M6 14L14 6M7.5 6H14V12.5",
    "zoomIn": "+M8.8 6.4V11.2M6.4 8.8H11.2", "zoomOut": "+M6.4 8.8H11.2",
}
BUTTONS = {
    "go-previous": "back", "go-next": "more", "go-up": "up", "go-down": "down", "pan-start": "back", "pan-end": "more", "pan-up": "up", "pan-down": "down", "go-home user-home": "home",
    "open-menu": "list", "view-more": "dots", "view-list": "rows", "view-grid view-app-grid": "grid", "view-compact": "columns", "view-dual": "dual", "view-refresh": "again", "system-search edit-find": "search",
    "zoom-in": "zoomIn", "zoom-out": "zoomOut", "list-add tab-new": "plus", "list-remove": "minus", "window-close": "close", "object-select emblem-ok": "check", "document-edit": "pen", "edit-delete user-trash user-trash-full": "bin",
    "edit-copy": "copy", "edit-undo": "undo", "document-open-recent folder-recent": "again", "user-bookmarks bookmark-new": "heart", "document-send": "send", "emblem-system preferences-system": "sliders",
    "folder folder-open folder-new folder-templates folder-publicshare inode-directory": "folder", "folder-documents text-x-generic": "page", "folder-download": "fetch", "folder-music": "note", "folder-pictures image-x-generic": "picture",
    "folder-videos": "film", "user-desktop computer video-display": "screen", "package-x-generic": "box", "drive-harddisk drive-harddisk-system drive-harddisk-solidstate drive-harddisk-usb drive-multidisk": "disk",
    "drive-removable-media drive-removable-media-usb media-removable media-flash": "usb", "media-eject": "eject", "network-workgroup network-server folder-remote": "globe", "phone multimedia-player": "phone",
    "dialog-question help-contents help-browser": "question", "dialog-warning": "warning", "dialog-error": "error", "dialog-information help-about": "info", "edit-clear edit-clear-all": "clear",
}


def outline(d, width=1.6):
    path, x, y = QPainterPath(), 0, 0
    for letter, rest in re.findall(r"([MLHVACZ])([^MLHVACZ]*)", d, re.I):
        n, own, key = [float(v) for v in re.findall(r"-?\d*\.?\d+", rest)], letter.islower(), letter.upper()
        if key == "Z":
            path.closeSubpath()
            x, y = path.currentPosition().x(), path.currentPosition().y()
        for i in range(0, len(n), size := dict(M=2, L=2, H=1, V=1, C=6, A=7).get(key, 1)):
            v, dx, dy = n[i:i + size], x * own, y * own
            if key == "A":  # a part of a circle, from its two ends
                (r, _, _, large, sweep), (u, w) = v[:5], (v[5] + dx, v[6] + dy)
                mx, my, half = (x + u) / 2, (y + w) / 2, math.dist((x, y), (u, w)) / 2
                r = max(r, half)
                off = math.sqrt(max(0, r * r - half * half)) / (half or 1) * (1 if large != sweep else -1)
                cx, cy = mx - off * (w - y) / 2, my + off * (u - x) / 2
                a, b = math.degrees(math.atan2(cy - y, x - cx)), math.degrees(math.atan2(cy - w, u - cx))
                path.arcTo(QRectF(cx - r, cy - r, 2 * r, 2 * r), a, -((a - b) % 360) if sweep else (b - a) % 360)
                x, y = u, w
                continue
            if key == "C":
                path.cubicTo(*(c + (dy if k % 2 else dx) for k, c in enumerate(v)))
            x, y = (v[0] + dx, y) if key == "H" else (x, v[0] + dy) if key == "V" else (v[-2] + dx, v[-1] + dy)
            if key == "M" and i == 0:
                path.moveTo(x, y)
            elif key != "C":
                path.lineTo(x, y)
    pen = QPainterPathStroker()
    pen.setWidth(width)
    pen.setCapStyle(Qt.PenCapStyle.RoundCap)
    pen.setJoinStyle(Qt.PenJoinStyle.RoundJoin)
    shape, out, i = pen.createStroke(path).simplified(), "", 0
    while i < shape.elementCount():
        e = shape.elementAt(i)
        three = [shape.elementAt(i + k) for k in range(3)] if e.isCurveTo() else [e]
        out += ("C" if e.isCurveTo() else "M" if e.isMoveTo() else "L") + " ".join(f"{p.x:.2f} {p.y:.2f}" for p in three)
        i += len(three)
    return out


# The same lines as pictures of their own: what a dialog is about, and the small marks on a file
SIGNS = {"dialog-question": ("question", "ink"), "dialog-warning": ("warning", "tint"), "org.xfce.settings.default-applications preferences-desktop-default-applications": ("heart", "tint"), "gnome-applications applications-other": ("grid", "ink"), "dialog-error": ("error", "tint"), "emblem-symbolic-link": ("link", "ink"), "emblem-readonly emblem-nowrite": ("lock", "ink"), "emblem-unreadable emblem-noread": ("lock", "tint")}


def signs(lines):
    folder = OUT / "scalable/status"
    for names, (key, color) in SIGNS.items():
        first, *more = names.split()
        ground = '<circle cx="10" cy="10" r="9.5" fill="#262626"/>' if first.startswith("emblem") else ""
        size = ' transform="translate(4 4) scale(.6)"' if ground else ""
        (folder / f"{first}.svg").write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 20 20">{ground}<g id="{color}" fill="{WHITE if color == "ink" else RED}"><path{size} fill-rule="evenodd" d="{outline(lines[key], 2.6 if ground else 1.4)}"/></g></svg>\n')
        for name in more:
            (folder / f"{name}.svg").symlink_to(f"{first}.svg")


def buttons():
    lines = dict(re.findall(r'string (\w+): "([^"]+)"', (Path(__file__).resolve().parent.parent / "Icons.qml").read_text())) | LINES
    signs(lines)
    for names, key in BUTTONS.items():
        d = lines[key].replace("+", lines["search"])
        first, *more = (f"{n}-symbolic.svg" for n in names.split())
        folder = OUT / "scalable/actions"
        (folder / first).write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="1 1 18 18"><g id="ink" fill="{WHITE}"><path fill-rule="evenodd" d="{outline(d)}"/></g></svg>\n')
        for name in more:
            (folder / name).symlink_to(first)


def write(where, names, dots, tile=False):
    first, *more = names.split()
    path = OUT / "scalable" / where / f"{first}.svg"
    path.write_text(svg(dots, tile))
    for name in more:
        (path.parent / f"{name}.svg").unlink(missing_ok=True)
        (path.parent / f"{name}.svg").symlink_to(path.name)


def every_type():
    """The theme below ours has a colored icon for most kinds of files, and an exact name wins. So each gets one of ours."""
    folder = OUT / "scalable/mimetypes"
    ours = {name: (folder / f"{names.split()[0]}.svg").name for names in FILES for name in names.split()}
    kinds = dict(l.strip().replace("/", "-").split(":") for f in glob.glob("/usr/share/mime/generic-icons") for l in open(f) if ":" in l)
    kinds |= {Path(f).stem.replace("/", "-"): None for f in glob.glob("/usr/share/icons/*/*/mimetypes/*.svg") if not f.endswith("-symbolic.svg")} | kinds
    for name, kind in kinds.items():
        if name in ours or name.startswith("inode"):
            continue
        near = {"image": "image-x-generic", "audio": "audio-x-generic", "video": "video-x-generic", "font": "font-x-generic", "message": "text-x-generic", "text": "text-x-generic"}.get(name.split("-")[0])
        guess = next((k for w, k in (("zip|compressed|archive|package|tar|rar|jar|flatpak", "package-x-generic"), ("sheet|excel|calc", "x-office-spreadsheet"), ("presentation|powerpoint|impress", "x-office-presentation"), ("executable|appimage", "application-x-executable"),
                                     ("disk|iso|image", "application-x-cd-image"), ("json|xml|script|source|src|sql", "application-json"), ("key|cert|encrypted|signature", "application-pgp-keys")) if re.search(w, name)), "text-x-generic")
        (folder / f"{name}.svg").unlink(missing_ok=True)
        (folder / f"{name}.svg").symlink_to(ours.get(kind) or ours[near or guess])


def main():
    QGuiApplication(sys.argv)
    base = os.environ.get("BASE", "Papirus-Dark")
    QIcon.setThemeSearchPaths([str(Path.home() / ".local/share/icons"), "/usr/local/share/icons", "/usr/share/icons", "/usr/share/pixmaps", str(Path.home() / ".local/share/flatpak/exports/share/icons"), "/var/lib/flatpak/exports/share/icons"])
    QIcon.setThemeName(base)
    for old in ("scalable", "color", "mono", "fine"):
        shutil.rmtree(OUT / old, ignore_errors=True)
    for style in ("color", "mono", "fine"):
        (OUT / style).mkdir(parents=True, exist_ok=True)
    parts = {"apps": "Applications", "places": "Places", "mimetypes": "MimeTypes", "devices": "Devices", "actions": "Actions", "status": "Status"}
    for part in parts:
        (OUT / "scalable" / part).mkdir(parents=True, exist_ok=True)
    (OUT / "index.theme").write_text(f"[Icon Theme]\nName=Dots\nComment=Black tiles and white dots\nInherits={base},Adwaita,hicolor\nDirectories=" + ",".join(f"scalable/{p}" for p in parts) + "\n"
        + "".join(f"\n[scalable/{p}]\nSize=64\nMinSize=8\nMaxSize=512\nType=Scalable\nContext={c}\n" for p, c in parts.items()))
    for group, make in ((PLACES, folder), (FILES, page)):
        for names, mark in group.items():
            write("places" if group is PLACES else "mimetypes", names, make(mark))
    every_type()
    buttons()
    for names, rows in DEVICES.items():
        write("devices", names, draw(rows))
        write("places", names, draw(rows))

    done, failed, drawn = {}, [], glyphs()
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
        rows = drawn.get(name) or (None if image.isNull() else reduced(image))
        if rows:
            done[name] = (OUT / "scalable/apps" / f"{name}.svg").write_text(board(rows))
            if "/" not in name and not image.isNull():
                color(image).save(str(OUT / "color" / f"{name}.png"))
                mono(image).save(str(OUT / "mono" / f"{name}.png"))
                # The logo itself in finer dots, for those who like that better
                if fine := app(image):
                    (OUT / "fine" / f"{name}.svg").write_text(svg(fine, True))
        else:
            failed.append(name)
    (OUT / "others.json").write_text(json.dumps(sorted(f.stem for f in (OUT / "color").glob("*.png"))))
    print(f"{len(done)} apps, {len(list(OUT.rglob('*.svg'))) - len(done)} others. No picture found for: {' '.join(sorted(set(failed))) or 'none'}")


if __name__ == "__main__":
    main()
