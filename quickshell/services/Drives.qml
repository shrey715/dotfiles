pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// USB drives and memory cards. A drive that is plugged in is opened by itself, and Eject makes it safe to pull out.
Singleton {
    id: root
    property var list: []            // { disk, name, parts: [{ path, name, mount, size, free, locked }] }
    property var busy: ({})          // disk -> true while it is being ejected
    property var problem: ({})       // disk -> why that did not work
    property bool first: true

    function note(what: string, disk: string, value: var): void { root[what] = Object.assign({}, root[what], { [disk]: value }); }
    function refresh(): void { if (look.running) look.again = true; else look.running = true; }
    function open(part: var): void { if (part.mount) Files.show(part.mount, []); else mount(part, true); }
    function mount(part: var, show: bool): void {
        Launch.app(["sh", "-c", `
            said=$(udisksctl mount -b "$1" 2>&1) || { notify-send -a "$3" "Mount failed" "\${said##*: }"; exit; }
            [ -n "$2" ] && ~/.local/bin/files "$(lsblk -no MOUNTPOINT "$1" | head -1)"
        `, "mount", part.path, show ? "1" : "", part.name], "drive", "");
    }
    // An encrypted one asks for its password in a terminal, and opens after that.
    function unlock(part: var): void { Launch.app(["kitty", "--title", "Unlock " + part.name, "sh", "-c", 'said=$(udisksctl unlock -b "$1") || { sleep 3; exit 1; }; at=${said##* as }; udisksctl mount -b "${at%.}" > /dev/null; ~/.local/bin/files "$(lsblk -no MOUNTPOINT "${at%.}" | head -1)"', "unlock", part.path], "kitty", ""); }
    function eject(drive: var): void {
        if (busy[drive.disk]) return;
        note("busy", drive.disk, true);
        note("problem", drive.disk, "");
        out.createObject(root, { drive });
    }
    // Everything is written first. If a program still uses it, it stays, and you hear which one.
    Component {
        id: out
        Process {
            id: one
            property var drive
            running: true
            command: ["sh", "-c", `
                disk=$1; shift
                for part in "$@"; do
                    at=$(lsblk -no MOUNTPOINT "$part" | head -1)
                    [ -z "$at" ] && continue
                    if ! udisksctl unmount -b "$part" > /dev/null 2>&1; then
                        who=$(fuser -m "$at" 2> /dev/null | tr -s ' ' '\\n' | grep . | sort -u | head -3 | xargs -r ps -o comm= -p | sort -u | paste -sd, | sed 's/,/, /g')
                        echo "In use\${who:+ by $who}"; exit 1
                    fi
                done
                udisksctl power-off -b "$disk" > /dev/null 2>&1 || udisksctl eject -b "$disk" > /dev/null 2>&1 || true
            `, "eject", drive.disk, ...drive.parts.map(p => p.path)]
            stdout: StdioCollector { id: said }
            onExited: code => {
                root.note("busy", drive.disk, false);
                if (code) { root.note("problem", drive.disk, said.text.trim()); Ui.show({ kind: "words", icon: Icons.usb, text: drive.name + ": " + said.text.trim(), alert: true }, 5000); }
                else Ui.show({ kind: "words", icon: Icons.usb, text: drive.name + " is safe to remove" }, 4000);
                root.refresh();
                one.destroy();
            }
        }
    }

    Process {
        id: look
        property bool again: false
        running: true
        command: ["lsblk", "-J", "-b", "-o", "PATH,LABEL,SIZE,FSAVAIL,RM,HOTPLUG,TRAN,MOUNTPOINT,TYPE,FSTYPE,MODEL"]
        stdout: StdioCollector {
            onStreamFinished: {
                let found;
                try { found = JSON.parse(text).blockdevices; } catch (e) { return; }
                const next = [];
                for (const disk of found) {
                    if (disk.type === "loop" || !(disk.tran === "usb" || disk.rm || disk.hotplug)) continue;
                    const inside = disk.children ?? [disk];
                    if (inside.some(p => p.mountpoint === "/" || p.mountpoint?.startsWith("/boot"))) continue;
                    const parts = inside.filter(p => p.fstype).map(p => ({ path: p.path, name: p.label || disk.model?.trim() || "Drive", mount: p.mountpoint ?? "", size: Number(p.size), free: Number(p.fsavail ?? 0), locked: p.fstype === "crypto_LUKS" }));
                    if (parts.length) next.push({ disk: disk.path, name: parts.length === 1 ? parts[0].name : disk.model?.trim() || parts[0].name, parts });
                }
                const before = root.list.map(d => d.disk);
                root.list = next;
                if (!root.first) for (const drive of next) if (!before.includes(drive.disk)) {
                    Ui.show({ kind: "words", icon: Icons.usb, text: drive.name + " connected" }, 3000);
                    drive.parts.filter(p => !p.mount && !p.locked).forEach((p, i) => root.mount(p, i === 0 && Prefs.now.drivesOpen));
                }
                root.first = false;
            }
        }
        onExited: if (again) { again = false; running = true; }
    }
    Timer { id: wait; interval: 500; onTriggered: root.refresh() }
    Process {
        id: listen
        running: true
        command: ["udisksctl", "monitor"]
        stdout: SplitParser { onRead: line => { if (/^\S+ (Added|Removed)|Filesystem|MountPoints/.test(line) || /interface/.test(line)) wait.restart(); } }
        onExited: retry.start()
    }
    Timer { id: retry; interval: 5000; onTriggered: listen.running = true }
}
