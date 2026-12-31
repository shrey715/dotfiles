pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T
import Quickshell
import Quickshell.Io
import qs
import qs.parts
import qs.services

// Fonts of apps. They live in the desktop's own settings, where GTK and Qt apps look.
Column {
    id: root
    spacing: 34
    property var now: ({})           // key -> value
    property string open: ""
    readonly property var kinds: [{ key: "shell", name: "Bar, dock and Settings" }, { key: "font-name", name: "Interface" }, { key: "document-font-name", name: "Documents" }, { key: "monospace-font-name", name: "Monospace" }]
    function family(key: string): string { return key === "shell" ? Theme.font : (now[key] ?? "").replace(/,?\s+[\d.]+$/, ""); }
    function size(key: string): int { return Number((now[key] ?? "").match(/([\d.]+)$/)?.[1] ?? 10); }
    function put(key: string, value: string): void { if (key === "shell") return Prefs.set("shellFont", value.replace(/ \d+$/, "")); now = Object.assign({}, now, { [key]: value }); Quickshell.execDetached(["gsettings", "set", "org.gnome.desktop.interface", key, value]); }

    Process {
        running: true
        command: ["sh", "-c", 'for k in font-name document-font-name monospace-font-name text-scaling-factor font-antialiasing font-hinting; do echo "$k|$(gsettings get org.gnome.desktop.interface $k | tr -d "\\047")"; done']
        stdout: StdioCollector { onStreamFinished: { const all = {}; for (const line of text.trim().split("\n")) { const [k, v] = line.split("|"); all[k] = v; } root.now = all; } }
    }
    component Options: Row {
        id: options
        property string key
        property var values: []
        height: 46
        spacing: 6
        Repeater { model: options.values; Pick { required property var modelData; anchors.verticalCenter: parent.verticalCenter; text: modelData.text; on: root.now[options.key] === modelData.value || Number(root.now[options.key]) === Number(modelData.value); onClicked: root.put(options.key, modelData.value) } }
    }
    Group {
        Line { name: "Text scale"; Options { key: "text-scaling-factor"; values: [{ text: "90%", value: "0.9" }, { text: "100%", value: "1.0" }, { text: "115%", value: "1.15" }, { text: "130%", value: "1.3" }, { text: "150%", value: "1.5" }] } }
        Line { name: "Antialiasing"; Options { key: "font-antialiasing"; values: [{ text: "Off", value: "none" }, { text: "Grayscale", value: "grayscale" }, { text: "Subpixel", value: "rgba" }] } }
        Line { name: "Hinting"; Options { key: "font-hinting"; values: [{ text: "Off", value: "none" }, { text: "Slight", value: "slight" }, { text: "Medium", value: "medium" }, { text: "Full", value: "full" }] } }
    }
    Repeater {
        model: root.kinds
        Entry {
            id: kind
            required property var modelData
            width: root.width
            icon: Icons.letter
            name: modelData.name
            note: modelData.key === "shell" ? Theme.font : root.now[modelData.key] ?? ""
            open: root.open === modelData.key
            onTapped: root.open = open ? "" : modelData.key
            side: [
                Button { visible: kind.modelData.key !== "shell"; anchors.verticalCenter: parent.verticalCenter; size: 30; icon.name: Icons.minus; onClicked: root.put(kind.modelData.key, root.family(kind.modelData.key) + " " + Math.max(6, root.size(kind.modelData.key) - 1)) },
                Button { visible: kind.modelData.key !== "shell"; anchors.verticalCenter: parent.verticalCenter; size: 30; icon.name: Icons.plus; onClicked: root.put(kind.modelData.key, root.family(kind.modelData.key) + " " + Math.min(24, root.size(kind.modelData.key) + 1)) }
            ]
            Column {
                width: parent.width
                spacing: 4
                Field { id: search; width: parent.width; placeholderText: "Search fonts" }
                ListView {
                    id: fonts
                    Free { view: fonts }
                    T.ScrollBar.vertical: Rail {}
                    width: parent.width
                    height: 240
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: ScriptModel { values: kind.open ? Qt.fontFamilies().filter(f => f.toLowerCase().includes(search.text.trim().toLowerCase())) : [] }
                    delegate: Rectangle {
                        Press { text: font.modelData; onClicked: root.put(kind.modelData.key, font.modelData + " " + root.size(kind.modelData.key)) }
                        id: font
                        required property string modelData
                        readonly property bool on: root.family(kind.modelData.key) === modelData
                        width: ListView.view.width
                        height: 38
                        radius: Theme.row(12)
                        color: on ? Theme.chosen : over.hovered ? Theme.raised : "transparent"
                        Text { textFormat: Text.PlainText; x: 12; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 24; elide: Text.ElideRight; text: font.modelData; color: Theme.ink; font { family: font.modelData; pixelSize: 15 } }
                        HoverHandler { id: over }
                    }
                }
            }
        }
    }
}
