pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.parts
import qs.services

Column {
    id: root
    spacing: 34
    property var all: []
    Process { running: true; command: [Prefs.ask, "layouts"]; stdout: StdioCollector { onStreamFinished: { try { root.all = JSON.parse(text); } catch (e) {} } } }

    Group {
        title: "Layouts"
        Repeater {
            model: Prefs.now.layouts
            Line {
                id: one
                required property var modelData
                required property int index
                name: modelData.name
                Pick { visible: one.index > 0; anchors.verticalCenter: parent.verticalCenter; text: "Primary"; onClicked: Prefs.set("layouts", [one.modelData, ...Prefs.now.layouts.filter((l, i) => i !== one.index)]) }
                Button { visible: Prefs.now.layouts.length > 1; anchors.verticalCenter: parent.verticalCenter; size: 30; icon.name: Icons.close; onClicked: Prefs.set("layouts", Prefs.now.layouts.filter((l, i) => i !== one.index)) }
            }
        }
        Field { id: search; visible: Prefs.now.layouts.length < 4; width: parent.width; placeholderText: "Add layout" }
        Repeater {
            model: ScriptModel { values: { const words = search.text.trim().toLowerCase(); return words ? root.all.filter(l => l.name.toLowerCase().includes(words) && !Prefs.now.layouts.some(o => o.name === l.name)).slice(0, 7) : []; } }
            Line { id: found; required property var modelData; name: modelData.name; Button { anchors.verticalCenter: parent.verticalCenter; size: 30; icon.name: Icons.plus; onClicked: { Prefs.set("layouts", [...Prefs.now.layouts, found.modelData]); search.text = ""; } } }
        }
        Line { visible: Prefs.now.layouts.length > 1; name: "Switch shortcut"; Choice { setting: "layoutKeys"; values: [{ text: "Alt Shift", value: "grp:alt_shift_toggle" }, { text: "Ctrl Shift", value: "grp:ctrl_shift_toggle" }, { text: "Right Alt", value: "grp:toggle" }, { text: "Caps Lock", value: "grp:caps_toggle" }] } }
    }
    Group {
        title: "Keys"
        Line { name: "Super key opens the launcher"; Flip { setting: "superAlone" } }
        Line { name: "Caps Lock key"; Choice { setting: "capsKey"; values: [{ text: "Caps Lock", value: "" }, { text: "Ctrl", value: "ctrl:nocaps" }, { text: "Escape", value: "caps:escape" }, { text: "Disabled", value: "caps:none" }] } }
        Line { name: "Num Lock at login"; Flip { setting: "numlock" } }
        Level { name: "Repeat delay"; setting: "keyDelay"; low: 150; high: 1000; step: 25; unit: " ms" }
        Level { name: "Repeat rate"; setting: "keyRate"; low: 5; high: 60 }
        Field { width: parent.width; placeholderText: "Test" }
    }
}
