pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.parts
import qs.services

// What may connect to this computer. ufw does the work, and asks for your password for every look and change.
Column {
    id: root
    spacing: 34
    property bool on: false
    property bool there: true
    property bool known: false       // whether the rules were read
    property var rules: []           // { to, from, does }
    property var open: []            // { port, kind, name }: what listens to the network now
    property bool busy: false
    property string problem: ""
    readonly property var usual: [{ name: "KDE Connect", rule: "KDEConnect", port: "1714" }, { name: "SSH server", rule: "OpenSSH", port: "22" }, { name: "Printer sharing", rule: "CUPS", port: "631" }]
    function lets(one: var): bool { return rules.some(r => r.does.startsWith("ALLOW") && (r.to === one.rule || r.to.split(/[:\/]/)[0] === one.port)); }

    FileView { path: "/etc/ufw/ufw.conf"; watchChanges: true; printErrors: false; onFileChanged: reload(); onLoaded: root.on = /^ENABLED=yes/m.test(text()); onLoadFailed: root.there = false }
    Process {
        id: look
        running: true
        command: ["sh", "-c", 'ss -tulnH | awk \'{ n = split($5, a, ":"); p = a[n]; h = substr($5, 1, length($5) - length(p) - 1); if (h !~ /^127\\.|^\\[::1\\]|^\\[?f[ef]|^2[23][0-9]\\./) print $1, p }\' | sort -u | while read -r k p; do echo "$k $p $(getent services "$p/$k" | cut -d" " -f1)"; done']
        stdout: StdioCollector {
            onStreamFinished: {
                const names = { "1716": "KDE Connect", "631": "Printing", "5353": "Device discovery", "22": "SSH", "3702": "Network discovery", "546": "DHCPv6" }, seen = {};
                for (const line of text.trim().split("\n").filter(Boolean)) { const [kind, port, name] = line.split(" "); if (!seen[port]) seen[port] = { port, kinds: [], name: names[port] || name || (Number(port) > 32767 ? "Temporary port" : "") }; seen[port].kinds.push(kind); }
                root.open = Object.keys(seen).map(k => seen[k]).sort((a, b) => a.port - b.port);
            }
        }
    }
    // Fixed commands, with what you typed only as a number. The rules come back with every change.
    function run(...what): void {
        if (busy) return;
        busy = true;
        problem = "";
        put.command = ["pkexec", "/bin/sh", "-c", `
            case $1 in
                on)    /usr/sbin/ufw allow "$2" > /dev/null; /usr/sbin/ufw --force enable > /dev/null ;;
                off)   /usr/sbin/ufw disable > /dev/null ;;
                allow) /usr/sbin/ufw allow "$2" > /dev/null ;;
                stop)  /usr/sbin/ufw --force delete allow "$2" > /dev/null ;;
            esac
            /usr/sbin/ufw status`, "firewall", ...what];
        put.running = true;
    }
    Process {
        id: put
        stdout: StdioCollector { id: said }
        stderr: StdioCollector { id: wrong }
        onExited: code => {
            root.busy = false;
            if (code) { if (code !== 126) root.problem = wrong.text.trim().split("\n").pop() || "Failed"; return; }
            root.rules = said.text.split("\n").map(l => /^(.+?)\s{2,}((?:ALLOW|DENY|REJECT|LIMIT)(?: \w+)?)\s{2,}(.+)$/.exec(l)).filter(m => m && !m[1].includes("(v6)")).map(m => ({ to: m[1].trim(), does: m[2], from: m[3].trim() }));
            root.known = true;
            look.running = true;
        }
    }

    Label { visible: !root.there; text: "ufw is not installed"; color: Theme.soft }
    Group {
        visible: root.there
        Line { name: "Firewall"; Switch { anchors.verticalCenter: parent.verticalCenter; busy: root.busy; on: root.on; onToggled: on ? root.run("off") : root.run("on", Phones.list.length ? "KDEConnect" : "5353/udp") } }
        Label { visible: root.problem !== ""; x: 0; width: parent.width; wrapMode: Text.Wrap; text: root.problem; size: 13; color: Theme.alert }
    }
    Group {
        visible: root.there && root.on
        title: "Allowed connections"
        Line { visible: !root.known; name: "Rules"; Pick { anchors.verticalCenter: parent.verticalCenter; text: "Show"; icon.name: Icons.lock; onClicked: root.run("show") } }
        Repeater {
            model: root.known ? root.usual : []
            Line { id: one; required property var modelData; name: modelData.name; Switch { anchors.verticalCenter: parent.verticalCenter; busy: root.busy; on: root.lets(one.modelData); onToggled: root.run(on ? "stop" : "allow", one.modelData.rule) } }
        }
        Repeater {
            model: root.rules.filter(r => !root.usual.some(u => r.to === u.rule || r.to.split(/[:\/]/)[0] === u.port))
            Line {
                id: rule
                required property var modelData
                name: modelData.to
                Label { anchors.verticalCenter: parent.verticalCenter; text: modelData.does.toLowerCase().replace(/^./, c => c.toUpperCase()) + (rule.modelData.from === "Anywhere" ? "" : " from " + rule.modelData.from); size: 13; color: Theme.soft }
                Button { visible: /^[\w:.\/-]+$/.test(rule.modelData.to) && rule.modelData.does.startsWith("ALLOW") && rule.modelData.from === "Anywhere"; anchors.verticalCenter: parent.verticalCenter; size: 30; icon.name: Icons.close; onClicked: root.run("stop", rule.modelData.to) }
            }
        }
        Row {
            visible: root.known
            x: 6
            height: 46
            spacing: 8
            Field { id: port; anchors.verticalCenter: parent.verticalCenter; width: 200; placeholderText: "Port"; onAccepted: add.clicked() }
            Pick {
                id: add
                readonly property bool good: /^\d{1,5}$/.test(port.text.trim()) && Number(port.text) > 0 && Number(port.text) < 65536
                anchors.verticalCenter: parent.verticalCenter
                text: "Allow"
                on: good
                onClicked: if (good) { root.run("allow", String(Number(port.text))); port.text = ""; }
            }
        }
    }
    Group {
        visible: root.open.length > 0
        title: "Listening services"
        Repeater { model: root.open; Line { required property var modelData; name: modelData.name || "Unknown"; Label { anchors.verticalCenter: parent.verticalCenter; text: modelData.port + "  " + modelData.kinds.join(", "); size: 13; color: Theme.soft } } }
    }
}
