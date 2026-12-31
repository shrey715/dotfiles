pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

// QML files of yours, in one folder (services/Own.qml): each with what changes it, and a field for a new one.
Group {
    id: root
    property string folder           // widgets or overlays
    property string hint
    property var used: name => false
    property var turn: (name, on) => {}
    signal begun(name: string)
    Repeater {
        model: ScriptModel { values: root.folder === "widgets" ? Own.widgets : Own.overlays }
        Line {
            id: one
            required property string modelData
            readonly property string path: Own.path(root.folder, modelData)
            readonly property bool instead: root.folder === "widgets" && modelData in Tiles.stock
            name: modelData
            note: Own.held.includes(path) ? "Paused: the shell crashed with it" : instead ? "In place of the built-in widget" : ""
            Pick { visible: Own.held.includes(one.path); anchors.verticalCenter: parent.verticalCenter; text: "Try again"; onClicked: Own.free(one.path) }
            Pick { anchors.verticalCenter: parent.verticalCenter; text: "Edit"; icon.name: Icons.pen; onClicked: Own.edit(one.path) }
            Button { anchors.verticalCenter: parent.verticalCenter; size: 30; icon.name: Icons.close; onClicked: Own.drop(one.path) }
            Switch { visible: !one.instead; anchors.verticalCenter: parent.verticalCenter; on: root.used(one.modelData); onToggled: root.turn(one.modelData, !on) }
        }
    }
    Item {
        width: parent.width
        height: 46
        function make(): void { const name = Own.start(root.folder, field.text); if (!name) return; field.text = ""; root.begun(name); }
        Field { id: field; x: 4; anchors.verticalCenter: parent.verticalCenter; width: parent.width - add.width - 18; height: 34; placeholderText: root.hint; onAccepted: parent.make() }
        Pick { id: add; anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } text: "Create"; icon.name: Icons.plus; onClicked: parent.make() }
    }
}
