pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.parts
import qs.services

Column {
    spacing: 34
    Group {
        Line { name: "Per display"; setting: "spaceCount"; Count { anchors.verticalCenter: parent.verticalCenter; from: 1; to: 9; value: Prefs.now.spaceCount; onAsked: number => Prefs.set("spaceCount", number) } }
        Line { name: "Fixed number"; Flip { setting: "spaceFixed" } }
        Line { name: "Wrap around"; Flip { setting: "spaceAround" } }
        Line { name: "Show name on switch"; Flip { setting: "spaceSay" } }
    }
    // Each has a workspace that a key shows over everything else.
    Group {
        id: hidden
        title: "Hidden apps"
        // The Shortcuts page can give one other keys.
        property var changed: ({})
        FileView { path: Quickshell.env("HOME") + "/.config/desktop/shortcuts.json"; printErrors: false; onLoaded: { try { hidden.changed = JSON.parse(text()); } catch (e) {} } }
        function key(app: var, at: int): string { return (changed["Hidden " + app.name] ?? "").split(" + ").filter(Boolean).map(k => k.charAt(0) + k.slice(1).toLowerCase()).join(" ") || (["Super M", "Super U", "Super O"][at] ?? "Super Alt " + (at + 1)); }
        Repeater {
            model: ScriptModel { values: Prefs.now.hiddenApps; objectProp: "id" }
            Line {
                id: app
                required property var modelData
                required property int index
                name: modelData.name
                picture: Apps.icon(modelData.id)
                Pick { anchors.verticalCenter: parent.verticalCenter; text: hidden.key(app.modelData, app.index); onClicked: Prefs.visit("Shortcuts") }
                Button { anchors.verticalCenter: parent.verticalCenter; size: 30; icon.name: Icons.close; onClicked: Prefs.set("hiddenApps", Prefs.now.hiddenApps.filter(a => a.id !== app.modelData.id)) }
            }
        }
        Field { id: search; width: parent.width; placeholderText: "Search apps" }
        Repeater {
            model: ScriptModel { values: { const words = search.text.trim().toLowerCase(); return !words ? [] : Apps.all.filter(a => !Prefs.now.hiddenApps.some(l => l.id === a.id) && a.name.toLowerCase().includes(words)).slice(0, 6); } }
            Line { id: found; required property var modelData; name: modelData.name; picture: Apps.picture(modelData.icon); Button { anchors.verticalCenter: parent.verticalCenter; size: 30; icon.name: Icons.plus; onClicked: { Prefs.set("hiddenApps", [...Prefs.now.hiddenApps, { id: found.modelData.id, name: found.modelData.name }]); search.text = ""; } } }
        }
    }
    Group {
        title: "Layout"
        Repeater {
            model: Prefs.now.spaceCount * Math.max(1, Quickshell.screens.length)
            Line {
                id: room
                required property int index
                readonly property string key: String(index + 1)
                name: "Workspace " + key
                note: Prefs.now.spaceNames[key] ?? ""
                Repeater {
                    model: [{ text: "Default", value: "" }, { text: "Dwindle", value: "dwindle" }, { text: "Master", value: "master" }, { text: "Scrolling", value: "scrolling" }, { text: "Monocle", value: "monocle" }]
                    Pick { required property var modelData; anchors.verticalCenter: parent?.verticalCenter; text: modelData.text; on: (Prefs.now.spaceLayouts[room.key] ?? "") === modelData.value; onClicked: { const next = Object.assign({}, Prefs.now.spaceLayouts); if (modelData.value) next[room.key] = modelData.value; else delete next[room.key]; Prefs.set("spaceLayouts", next); } }
                }
            }
        }
    }
    Group {
        title: "Names"
        Repeater {
            model: Prefs.now.spaceCount * Math.max(1, Quickshell.screens.length)
            Line {
                id: one
                required property int index
                readonly property string key: String(index + 1)
                name: "Workspace " + key
                Field {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 220
                    placeholderText: one.key
                    Component.onCompleted: text = Prefs.now.spaceNames[one.key] ?? ""
                    onTextChanged: { const next = Object.assign({}, Prefs.now.spaceNames), name = text.trim().slice(0, 16); if (name) next[one.key] = name; else delete next[one.key]; Prefs.set("spaceNames", next); }
                }
            }
        }
    }
}
