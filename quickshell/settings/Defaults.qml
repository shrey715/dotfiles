pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.parts
import qs.services

Column {
    id: root
    spacing: 6
    property var kinds: []
    property string open: ""
    Process { id: ask; running: true; command: [Prefs.ask, "defaults", ...(type.text.trim().length > 1 ? [type.text.trim()] : [])]; stdout: StdioCollector { onStreamFinished: { try { root.kinds = JSON.parse(text); } catch (e) {} } } }
    Process { id: put; onExited: ask.running = true }

    Field { id: type; width: parent.width; hint: "File type, such as .zip or .mp4"; input.onTextChanged: later.restart() }
    Timer { id: later; interval: 250; onTriggered: { ask.running = false; ask.running = true; } }
    Repeater {
        model: ScriptModel { values: root.kinds; objectProp: "kind" }
        Entry {
            id: row
            required property var modelData
            width: root.width
            name: modelData.kind
            note: modelData.name
            icon: ({ Browser: Icons.globe, Mail: Icons.mail, Folders: Icons.folder, Text: Icons.list, Pictures: Icons.picture, Videos: Icons.film, Music: Icons.note, PDF: Icons.page, Archives: Icons.box })[modelData.kind] ?? Icons.grid
            picture: { const now = modelData.apps.find(a => a.id === modelData.now); return now ? Apps.picture(now.icon) : ""; }
            open: root.open === modelData.kind
            onTapped: root.open = open ? "" : modelData.kind
            Flow {
                width: parent.width
                spacing: 6
                Repeater {
                    model: row.modelData.apps
                    Rectangle {
                        id: app
                        required property var modelData
                        readonly property bool on: modelData.id === row.modelData.now
                        width: name.implicitWidth + 58
                        height: 38
                        radius: Theme.knob(38)
                        color: on ? Theme.chosen : over.hovered ? Qt.lighter(Theme.raised, 1.35) : Theme.raised
                        Behavior on color { ColorAnimation { duration: Theme.fast } }
                        Image { x: 11; anchors.verticalCenter: parent.verticalCenter; width: 22; height: 22; source: Apps.picture(app.modelData.icon); sourceSize: Qt.size(44, 44) }
                        Label { id: name; x: 42; anchors.verticalCenter: parent.verticalCenter; text: app.modelData.name; size: 13; strong: true; color: Theme.ink }
                        HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                        TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: { put.command = [Prefs.ask, "choose", app.modelData.id, ...app.modelData.types]; put.running = true; } }
                    }
                }
            }
        }
    }
    Item { width: 1; height: 10 }
    Group {
        title: "Hidden from the launcher"
        visible: Prefs.now.appsHidden.length > 0
        Repeater {
            model: ScriptModel { values: Prefs.now.appsHidden }
            Line { id: gone; required property string modelData; readonly property var entry: DesktopEntries.byId(modelData); name: entry?.name ?? modelData; picture: Apps.picture(entry?.icon ?? ""); Pick { anchors.verticalCenter: parent.verticalCenter; text: "Show again"; onTapped: Prefs.set("appsHidden", Prefs.now.appsHidden.filter(a => a !== gone.modelData)) } }
        }
    }
}
