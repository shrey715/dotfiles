pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Everything NetworkManager knows beyond Wi-Fi: cables, VPNs, hotspot, and Cloudflare WARP. It asks nmcli,
// and only when `nmcli monitor` says that something changed.
Singleton {
    id: root
    property var connections: []   // { name, id, type, on, state, device, auto }
    property var devices: []       // { name, type, state, on, connection, address, speed, cable, ip, gateway, dns }
    property bool warpThere: false
    property string warp: ""       // Connected, Connecting, Disconnected
    property bool wifiOn: true
    property var busy: ({})        // by id: "up", "down"
    property var problem: ({})     // by id: what went wrong
    property string asking: ""     // the VPN that wants a password

    readonly property var wired: devices.filter(d => d.type === "ethernet")
    readonly property var wiredProfiles: connections.filter(c => c.type === "802-3-ethernet")
    readonly property var vpns: connections.filter(c => c.type === "vpn" || c.type === "wireguard")
    readonly property var phones: connections.filter(c => c.type === "bluetooth")
    readonly property var hotspot: connections.find(c => c.on && c.type === "802-11-wireless" && c.name === "Hotspot") ?? null
    readonly property var cable: wired.find(d => d.on) ?? null
    readonly property var wifi: devices.find(d => d.type === "wifi") ?? null
    readonly property var main: cable ?? (wifi?.on ? wifi : null) ?? devices.find(d => d.on && d.type === "bt") ?? null
    readonly property bool vpnOn: warp === "Connected" || vpns.some(v => v.on)
    readonly property string vpnName: vpns.find(v => v.on)?.name ?? (warp === "Connected" ? "Cloudflare WARP" : "")
    readonly property bool airplane: !wifiOn && !devices.some(d => d.on && d.type !== "wifi")

    // ---- asking

    function parts(line: string): var { return line.replace(/\\:/g, "\u0000").split(":").map(p => p.replace(/\u0000/g, ":").replace(/\\\\/g, "\\")); }
    // Networks in hotels and cafés want something first. NetworkManager notices, and this opens the page: any address
    // without encryption leads there.
    property bool portal: false
    onPortalChanged: if (portal) Ui.show({ kind: "words", icon: Icons.wifi, text: "This Wi-Fi needs a sign-in", choice: "Open", run: signIn }, 15000)
    function signIn(): void { Launch.app(["xdg-open", "http://neverssl.com/"], "", ""); }
    function refresh(): void { if (ask.running) again.restart(); else ask.running = true; }

    Process {
        id: monitor
        running: true
        command: ["env", "LC_ALL=C", "nmcli", "monitor"]
        stdout: SplitParser { onRead: again.restart() }
        onExited: comeBack.start()
    }
    Timer { id: comeBack; interval: 5000; onTriggered: { monitor.running = true; root.refresh(); } }
    Timer { id: again; interval: 250; onTriggered: root.refresh() }
    Component.onCompleted: refresh()

    Process {
        id: ask
        command: ["sh", "-c", `
            nmcli -t -f NAME,UUID,TYPE,ACTIVE,STATE,DEVICE,AUTOCONNECT connection show; echo =
            nmcli -t -f GENERAL,CAPABILITIES,WIRED-PROPERTIES,IP4 device show; echo =
            nmcli radio wifi; echo =
            nmcli -t -f CONNECTIVITY general; echo =
            command -v warp-cli > /dev/null && timeout 4 warp-cli -j status 2> /dev/null | tr -d '\\n'`]
        stdout: StdioCollector {
            onStreamFinished: {
                const [connections, devices, wifi, reach, warp] = text.split(/^=$/m);
                root.connections = connections.trim().split("\n").filter(Boolean).map(line => {
                    const [name, id, type, on, state, device, auto] = root.parts(line);
                    return { name, id, type, on: on === "yes" && state === "activated", state, device, auto: auto === "yes" };
                });
                root.devices = devices.trim().split(/\n\s*\n/).map(block => {
                    const d = {};
                    for (const line of block.split("\n")) { const at = line.indexOf(":"); d[line.slice(0, at)] = line.slice(at + 1).replace(/\\:/g, ":"); }
                    return { name: d["GENERAL.DEVICE"], type: d["GENERAL.TYPE"], state: d["GENERAL.STATE"] ?? "", on: (d["GENERAL.STATE"] ?? "").startsWith("100"), connection: d["GENERAL.CONNECTION"] ?? "", address: d["GENERAL.HWADDR"] ?? "",
                        speed: d["CAPABILITIES.SPEED"] ?? "", cable: d["WIRED-PROPERTIES.CARRIER"] === "on", ip: (d["IP4.ADDRESS[1]"] ?? "").replace(/\/.*/, ""), gateway: d["IP4.GATEWAY"] ?? "", dns: d["IP4.DNS[1]"] ?? "" };
                }).filter(d => d.name && !["loopback", "bridge", "wifi-p2p", "tun"].includes(d.type) && !/^(veth|br-|virbr|docker)/.test(d.name));
                root.wifiOn = wifi.trim() === "enabled";
                root.portal = reach.trim() === "portal";
                root.warpThere = (warp ?? "").trim() !== "";
                try { root.warp = JSON.parse(warp).status; } catch (e) { root.warp = ""; }
                if (root.warp === "Connecting") again.restart();
            }
        }
    }

    // ---- doing

    function mark(id: string, what: string): void { busy = Object.assign({}, busy, { [id]: what }); }
    function complain(id: string, what: string): void { problem = Object.assign({}, problem, { [id]: what }); }

    component Job: Process {
        id: job
        property string id
        property string secret: ""
        property string said: ""
        property var then: null
        stdinEnabled: true
        // The password goes in through a pipe, so no other program can read it from the list of processes.
        onStarted: { if (secret) write(secret + "\n"); secret = ""; stdinEnabled = false; }
        stdout: StdioCollector { id: out }
        stderr: StdioCollector { onStreamFinished: job.said = text.trim().split("\n").pop() ?? "" }
        onExited: code => {
            root.mark(id, "");
            root.complain(id, code ? root.plain(said) : "");
            if (then) then(code, out.text);
            again.restart();
            destroy(1000);
        }
    }
    Component { id: jobs; Job {} }
    function work(id: string, command: var, secret: string, then: var): void {
        complain(id, "");
        jobs.createObject(root, { id, command, secret, then, running: true });
    }
    // nmcli's words, shorter
    function plain(text: string): string {
        if (/secrets were required|no secrets|password/i.test(text)) return "Incorrect password";
        if (/timeout|timed out|too long/i.test(text)) return "Server not responding";
        if (/no suitable device|carrier|unavailable/i.test(text)) return "Cable unplugged";
        if (/not authorized|insufficient/i.test(text)) return "Permission denied";
        return text.replace(/^Error:\s*/, "").replace(/^Connection activation failed:\s*/, "").slice(0, 90) || "Failed";
    }

    function up(c: var, password: string): void {
        asking = "";
        mark(c.id, "up");
        const command = ["nmcli", "--wait", "40", "connection", "up", "uuid", c.id];
        if (password) return work(c.id, [...command, "passwd-file", "/dev/stdin"], "vpn.secrets.password:" + password, code => { if (code && root.problem[c.id].startsWith("Incorrect password")) root.asking = c.id; });
        if (c.type !== "vpn") return work(c.id, command, "", null);
        // Ask first when NetworkManager has no password saved. This looks whether there is one, and not at it.
        work(c.id, ["sh", "-c", '[ -n "$(nmcli -s -g vpn.secrets connection show uuid "$1")" ] || exit 77; exec nmcli --wait 40 connection up uuid "$1"', "vpn", c.id], "", (code, text) => {
            if (code === 77 || code && root.problem[c.id].startsWith("Incorrect password")) { if (code === 77) root.complain(c.id, ""); root.asking = c.id; }
        });
    }
    function down(c: var): void { mark(c.id, "down"); work(c.id, ["nmcli", "connection", "down", "uuid", c.id], "", null); }
    function toggle(c: var): void { if (asking === c.id) asking = ""; else if (c.on || busy[c.id]) down(c); else up(c, ""); }
    function toggleWarp(): void { mark("warp", warp === "Connected" ? "down" : "up"); work("warp", ["warp-cli", warp === "Connected" ? "disconnect" : "connect"], "", null); }
    // The switch in the panel: off turns everything off, on takes the last one used.
    function toggleVpn(): void {
        const on = vpns.find(v => v.on);
        if (on) down(on);
        if (warp === "Connected") toggleWarp();
        if (on || warp === "Connected") return;
        const c = vpns.find(v => v.id === lastVpn) ?? vpns[0];
        if (lastVpn === "warp" || !c) { if (warpThere) toggleWarp(); }
        else up(c, "");
    }
    property string lastVpn: ""
    onVpnsChanged: { const on = vpns.find(v => v.on); if (on) remember(on.id); }
    onWarpChanged: if (warp === "Connected") remember("warp")
    function remember(id: string): void { if (id === lastVpn) return; lastVpn = id; saved.setText(id); }
    FileView { id: saved; path: Quickshell.statePath("vpn"); printErrors: false; onLoaded: root.lastVpn = text().trim() }

    function setAuto(c: var, on: bool): void { work(c.id, ["nmcli", "connection", "modify", "uuid", c.id, "connection.autoconnect", on ? "yes" : "no"], "", null); }
    function forget(c: var): void { work(c.id, ["nmcli", "connection", "delete", "uuid", c.id], "", null); }
    // Only when you ask to see it
    function reveal(c: var, then: var): void { work(c.id, ["nmcli", "-s", "-e", "no", "-g", "802-11-wireless-security.psk", "connection", "show", "uuid", c.id], "", (code, text) => then(text.trim())); }
    // For a phone's camera. The password only goes through pipes. Rows of # and spaces, two for each square.
    function share(c: var, then: var): void {
        work(c.id, ["sh", "-c", `
            command -v qrencode > /dev/null || { echo "qrencode is not installed" >&2; exit 5; }
            get() { nmcli -s -e no -g "$1" connection show uuid "$id"; }
            safe() { sed 's/[\\\\;,:"]/\\\\&/g'; }
            id=$1; name=$(get 802-11-wireless.ssid | safe); word=$(get 802-11-wireless-security.psk | safe); hidden=$(get 802-11-wireless.hidden)
            { printf 'WIFI:T:%s;S:%s;' "$([ -n "$word" ] && echo WPA || echo nopass)" "$name"; [ -n "$word" ] && printf 'P:%s;' "$word"; [ "$hidden" = yes ] && printf 'H:true;'; printf ';'; } | qrencode -t ASCII -m 2 -l M`, "share", c.id], "", (code, text) => then(code ? [] : text.replace(/\n$/, "").split("\n")));
    }
    function setAirplane(on: bool): void { work("airplane", ["sh", "-c", on ? "nmcli radio all off; bluetoothctl power off" : "nmcli radio all on; bluetoothctl power on"], "", null); }
    function setHotspot(on: bool): void {
        mark("hotspot", on ? "up" : "down");
        work("hotspot", on ? ["nmcli", "device", "wifi", "hotspot", "con-name", "Hotspot", "ssid", Quickshell.env("USER") + "-laptop"] : ["nmcli", "connection", "down", "Hotspot"], "", null);
    }
    function joinHidden(name: string, password: string): void {
        mark("hidden", "up");
        work("hidden", ["sh", "-c", `nmcli connection add type wifi con-name "$1" ssid "$1" 802-11-wireless.hidden yes ${password ? "wifi-sec.key-mgmt wpa-psk" : ""} > /dev/null && nmcli --wait 30 connection up "$1" ${password ? "passwd-file /dev/stdin" : ""} || { nmcli connection delete "$1" > /dev/null; exit 4; }`, "hidden", name], password ? "802-11-wireless-security.psk:" + password : "", null);
    }
    function importVpn(): void {
        Ui.close();
        work("import", ["sh", "-c", `f=$("$HOME/.local/bin/desk-files" --title="Import VPN" --file-filter="VPN files | *.ovpn *.conf") || exit 0
            case "$f" in *.conf) grep -q "^\\[Interface\\]" "$f" && t=wireguard || t=openvpn ;; *) t=openvpn ;; esac
            if said=$(nmcli connection import type $t file "$f" 2>&1); then notify-send -a Network "VPN added" "$(basename "$f")"; else notify-send -a Network "VPN import failed" "$said"; fi`], "", null);
    }

    // ---- how fast, while someone looks

    property bool watched: false
    property real downRate: 0
    property real upRate: 0
    property var history: []
    property var before: null
    onWatchedChanged: { before = null; history = []; downRate = upRate = 0; }
    Timer { interval: 1000; repeat: true; running: root.watched && root.main !== null; triggeredOnStart: true; onTriggered: traffic.reload() }
    FileView {
        id: traffic
        path: "/proc/net/dev"
        onLoaded: {
            const line = text().split("\n").find(l => l.trim().startsWith((root.main?.name ?? "?") + ":"));
            if (!line) return;
            const n = line.split(":")[1].trim().split(/\s+/).map(Number), at = Date.now();
            if (root.before) {
                const s = (at - root.before.at) / 1000;
                root.downRate = Math.max(0, (n[0] - root.before.down) / s);
                root.upRate = Math.max(0, (n[8] - root.before.up) / s);
                root.history = [...root.history, root.downRate].slice(-48);
            }
            root.before = { down: n[0], up: n[8], at };
        }
    }
    function rate(bytes: real): string { return bytes >= 1e6 ? (bytes / 1e6).toFixed(1) + " MB/s" : bytes >= 1e3 ? Math.round(bytes / 1e3) + " kB/s" : Math.round(bytes) + " B/s"; }
}
