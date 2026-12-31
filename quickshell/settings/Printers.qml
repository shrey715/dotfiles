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
    property var list: null
    Process { id: ask; running: true; command: [Prefs.ask, "printers"]; stdout: StdioCollector { onStreamFinished: { try { root.list = JSON.parse(text); } catch (e) {} } } }
    Process { id: put; onExited: ask.running = true }
    function run(...words): void { put.command = words; put.running = true; }
    Repeater {
        model: root.list ?? []
        Entry {
            id: one
            required property var modelData
            width: root.width
            icon: Icons.printer
            name: modelData.name.replace(/[-_]/g, " ")
            note: modelData.on ? modelData.usual ? "Default" : "" : modelData.note
            bad: !modelData.on
            side: [
                Pick { visible: !one.modelData.usual; anchors.verticalCenter: parent.verticalCenter; text: "Set as default"; onClicked: root.run("lpoptions", "-d", one.modelData.name) },
                Switch { anchors.verticalCenter: parent.verticalCenter; on: one.modelData.on; onToggled: root.run(on ? "cupsdisable" : "cupsenable", one.modelData.name) }
            ]
        }
    }
    Label { visible: root.list !== null && !root.list.length; x: 0; text: "No printers"; color: Theme.soft }
    Entry { width: root.width; icon: Icons.plus; name: "Manage printers"; onTapped: Launch.app(["xdg-open", "http://localhost:631/admin"], "", "") }
}
