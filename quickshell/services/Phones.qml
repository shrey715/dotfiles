pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Your phone and tablet, through KDE Connect. It looks again whenever KDE Connect says something changed.
Singleton {
    id: root
    property var list: []
    readonly property var near: list.filter(d => d.here)
    readonly property var phone: near.find(d => d.type === "phone") ?? near[0] ?? null
    readonly property string about: near.length > 1 ? near.length + " devices" : phone ? phone.battery >= 0 ? phone.battery + "%" + (phone.charging ? ", charging" : "") : "Connected" : list.length ? "Offline" : ""

    function icon(device: var): string { return device?.type === "phone" ? Icons.phone : Icons.tablet; }
    function refresh(): void { if (look.running) look.again = true; else look.running = true; }
    // Looks around the network once more, for one that was asleep.
    function search(): void { call("", "daemon", "forceOnNetworkChange"); wait.restart(); }

    function call(path: string, what: string, method: string, ...args): void {
        Quickshell.execDetached(["busctl", "--user", "call", "org.kde.kdeconnect", "/modules/kdeconnect" + path, "org.kde.kdeconnect." + what, method, ...args]);
        wait.restart();
    }
    function part(device: var, name: string, method: string, ...args): void { call("/devices/" + device.id + "/" + name, "device." + name, method, ...args); }
    function ring(device: var): void { part(device, "findmyphone", "ring"); Ui.show({ kind: "words", icon: icon(device), text: "Ringing " + device.name }, 2000); }
    function clipboard(device: var): void { part(device, "clipboard", "sendClipboard"); Ui.show({ kind: "words", icon: Icons.clip, text: "Clipboard sent" }, 1600); }
    function send(device: var): void {
        pick.device = device;
        pick.running = true;
    }
    // Files from elsewhere, as addresses with a space between them, to whichever is in reach. With two it is the phone.
    function give(files: string): void {
        const all = files.split(/\s+/).filter(f => f.startsWith("file://"));
        if (!phone) return Ui.show({ kind: "words", icon: Icons.phone, text: "No device connected", alert: true }, 3000);
        if (all.length) hand(all, phone);
    }
    function hand(all: var, device: var): void {
        part(device, "share", "shareUrls", "as", String(all.length), ...all);
        Ui.show({ kind: "words", icon: Icons.send, text: "Sending " + (all.length > 1 ? all.length + " files" : decodeURIComponent(all[0].split("/").pop())) + " to " + device.name }, 2600);
    }
    function browse(device: var): void {
        const path = "/modules/kdeconnect/devices/" + device.id + "/sftp";
        Launch.app(["sh", "-c", `
            ask() { busctl --user call org.kde.kdeconnect "$1" org.kde.kdeconnect.device.sftp "$2"; }
            if [ "$(ask "$1" mountAndWait)" = "b true" ]; then ~/.local/bin/files "$(ask "$1" mountPoint | sed 's/^s "//; s/"$//')"
            else notify-send -a "$2" "Can't open files" "$(ask "$1" getMountError | sed 's/^s "//; s/"$//')"; fi
        `, "browse", path, device.name], "phone", "");
    }
    function pair(device: var): void { call("/devices/" + device.id, "device", "requestPairing"); }
    function accept(device: var): void { call("/devices/" + device.id, "device", "acceptPairing"); }
    function refuse(device: var): void { call("/devices/" + device.id, "device", "cancelPairing"); }
    function forget(device: var): void { call("/devices/" + device.id, "device", "unpair"); }

    Process {
        id: pick
        property var device
        command: [Prefs.files, "--multiple", "--separator=\n", "--title=Send to " + (device?.name ?? "")]
        stdout: StdioCollector {
            onStreamFinished: {
                const files = text.split("\n").filter(Boolean);
                if (!files.length) return;
                root.part(pick.device, "share", "shareUrls", "as", String(files.length), ...files.map(f => "file://" + f.split("/").map(encodeURIComponent).join("/")));
                Ui.show({ kind: "words", icon: Icons.send, text: files.length > 1 ? "Sending " + files.length + " files" : "Sending " + files[0].split("/").pop() }, 2400);
            }
        }
    }
    Process {
        id: look
        property bool again: false
        running: true
        command: [Prefs.ask, "phones"]
        stdout: StdioCollector {
            onStreamFinished: {
                let next;
                try { next = JSON.parse(text); } catch (e) { return; }
                for (const d of next) {
                    const old = root.list.find(o => o.id === d.id);
                    if (d.asks && !old?.asks) { Ui.show({ kind: "words", icon: root.icon(d), text: d.name + " requests pairing" }, 8000); }
                    if (Ui.settled && d.here && old && d.battery >= 0 && d.battery <= 15 && old.battery > 15 && !d.charging) Ui.show({ kind: "words", icon: root.icon(d), text: d.name + " at " + d.battery + "%", alert: true }, 6000);
                }
                root.list = next;
            }
        }
        onExited: if (again) { again = false; running = true; }
    }
    Timer { id: wait; interval: 350; onTriggered: root.refresh() }
    Process {
        id: listen
        running: true
        command: ["gdbus", "monitor", "--session", "--dest", "org.kde.kdeconnect"]
        // Notifications of the phone come by here too, and those say nothing about the list.
        stdout: SplitParser { onRead: line => { if (!/notification(Posted|Removed|Updated)|mpris/i.test(line)) wait.restart(); } }
        onExited: retry.start()
    }
    Timer { id: retry; interval: 5000; onTriggered: listen.running = true }
}
