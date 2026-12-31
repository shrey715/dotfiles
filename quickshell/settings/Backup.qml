pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.parts
import qs.services

// What you changed, and a file to keep it in.
Column {
    id: root
    spacing: 34
    property bool sure: false
    // Everything this desktop keeps for you, in one file. Wi-Fi and passwords aren't in it.
    Process {
        id: out
        command: ["sh", "-c", 'f=$("$HOME/.local/bin/desk-files" --save --title="Export settings" --filename="$HOME/desktop-settings-$(date +%Y-%m-%d).tar.gz") || exit 0; cd "$HOME/.config" && tar czf "$f" --ignore-failed-read $(ls -d desktop/settings.json desktop/looks.json desktop/shortcuts.json desktop/rules.json desktop/titlebars desktop/widgets desktop/overlays commands/commands.json autostart 2>/dev/null) && echo saved']
        stdout: StdioCollector { onStreamFinished: if (text.trim()) Ui.show({ kind: "words", icon: Icons.box, text: "Settings exported" }, 2400) }
    }
    property bool all: false         // also what can run something
    Process {
        id: back
        command: ["sh", "-c", 'f=$("$HOME/.local/bin/desk-files" --title="Import settings" --file-filter="Settings | *.tar.gz") || exit 0; tar tzf "$f" | grep -qx "desktop/settings.json" && ! tar tvzf "$f" | grep -qv "^[-d]" || { echo wrong; exit; }; cd "$HOME/.config" && cp -r desktop "desktop.before-$(date +%s)" && for p in desktop/settings.json desktop/looks.json desktop/shortcuts.json desktop/titlebars $1; do tar xzf "$f" --no-same-owner --no-overwrite-dir "$p" 2>/dev/null; done; echo loaded', "load", root.all ? "commands/commands.json autostart desktop/widgets desktop/overlays" : ""]
        stdout: StdioCollector { onStreamFinished: { const said = text.trim(); if (said === "wrong") Ui.show({ kind: "words", icon: Icons.box, text: "Not a settings file", alert: true }, 3000); else if (said) Prefs.reread(); } }
    }
    Group {
        Line { name: "Settings file"; note: Prefs.broken; Pick { anchors.verticalCenter: parent.verticalCenter; text: "Edit"; icon.name: Icons.pen; onClicked: Prefs.edit() } Pick { anchors.verticalCenter: parent.verticalCenter; text: "Export"; onClicked: out.running = true } Pick { anchors.verticalCenter: parent.verticalCenter; text: "Import"; onClicked: back.running = true } }
        Line { name: "Import commands, startup apps and your QML"; Switch { anchors.verticalCenter: parent.verticalCenter; on: root.all; onToggled: root.all = !on } }
    }
    Repeater {
        model: ScriptModel { values: Prefs.parts.filter(p => Prefs.changed(p.keys)); objectProp: "name" }
        Group {
            id: part
            required property var modelData
            title: modelData.name
            Repeater {
                model: ScriptModel { values: part.modelData.keys.filter(k => k in Prefs.saved) }
                Line {
                    id: one
                    required property string modelData
                    function words(v: var): string { return typeof v === "boolean" ? v ? "On" : "Off" : v === null || v === "" ? "None" : typeof v === "object" ? Array.isArray(v) ? v.length + (v.length === 1 ? " item" : " items") : "Custom" : String(v).split("\n")[0].slice(0, 40).replace(/^[a-z]/, c => c.toUpperCase()); }
                    name: Prefs.title(modelData)
                    Label { anchors.verticalCenter: parent.verticalCenter; text: one.words(Prefs.saved[one.modelData]); size: 13; color: Theme.soft }
                    Button { anchors.verticalCenter: parent.verticalCenter; size: 30; icon.name: Icons.again; onClicked: Prefs.reset([one.modelData]) }
                }
            }
        }
    }
    Pick {
        visible: Object.keys(Prefs.saved).length > 0
        text: root.sure ? "Confirm" : "Reset all settings"
        bad: true
        onClicked: { if (root.sure) Prefs.reset(Object.keys(Prefs.saved).filter(k => k in Prefs.standard)); root.sure = !root.sure; unsure.restart(); }
        Timer { id: unsure; interval: 3000; onTriggered: root.sure = false }
    }
}
