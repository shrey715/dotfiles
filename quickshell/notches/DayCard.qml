pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

// What happens on the day you picked in the month, and a line to add something.
Rectangle {
    id: root
    readonly property string day: Agenda.chosen
    readonly property var list: Agenda.days[day] ?? []
    width: Theme.panel
    height: rows.height + 24
    radius: Theme.round
    color: Theme.card; border { width: Theme.hair; color: Theme.line }
    Column {
        id: rows
        x: 12
        y: 12
        width: parent.width - 24
        spacing: 4
        Repeater {
            model: ScriptModel { values: root.list.slice(0, 5) }
            Item {
                id: one
                required property var modelData
                width: rows.width
                height: 40
                HoverHandler { id: over }
                Rectangle { x: 4; anchors.verticalCenter: parent.verticalCenter; width: 3; height: 26; radius: 2; color: one.modelData.id ? Theme.ink : Theme.second }
                Label { id: at; x: 18; width: 60; anchors.verticalCenter: parent.verticalCenter; text: one.modelData.day || one.modelData.from.slice(0, 10) !== root.day ? "All day" : Prefs.clock(new Date(one.modelData.from)); size: 13; color: Theme.soft }
                Column {
                    anchors { left: at.right; leftMargin: 8; right: parent.right; rightMargin: over.hovered && one.modelData.id ? 40 : 6; verticalCenter: parent.verticalCenter }
                    Label { width: parent.width; text: one.modelData.title; strong: true }
                    Label { width: parent.width; visible: text !== ""; text: [one.modelData.place, one.modelData.calendar].filter(Boolean).join("  ·  "); size: 12; color: Theme.soft }
                }
                Button { visible: over.hovered && one.modelData.id !== ""; anchors { right: parent.right; rightMargin: 2; verticalCenter: parent.verticalCenter } size: 30; icon.name: Icons.close; onClicked: Agenda.drop(one.modelData.id) }
            }
        }
        Label { visible: root.list.length > 5; x: 18; height: 24; text: (root.list.length - 5) + " more"; size: 12; color: Theme.soft }
        Field { width: parent.width; placeholderText: "New event: 14:30 title"; onAccepted: if (text.trim()) { Agenda.add(root.day, text); text = ""; } }
    }
}
