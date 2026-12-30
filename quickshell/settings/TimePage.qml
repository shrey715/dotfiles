pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

// How long each app had the focus: seven days, and the apps of one of them.
Column {
    id: root
    spacing: 34
    property int back: 0             // how many days before today is shown
    readonly property var week: { Usage.days; const all = []; for (let i = 6; i >= 0; i--) { const d = new Date(); d.setDate(d.getDate() - i); all.push({ key: Qt.formatDate(d, "yyyy-MM-dd"), name: i ? Qt.formatDate(d, "ddd") : "Today", back: i }); } return all; }
    readonly property string day: week[6 - back].key
    readonly property real most: Math.max(3600, ...week.map(d => Usage.sum(d.key)))
    readonly property var apps: Object.entries(Usage.days[day] ?? {}).filter(a => a[1] >= 30).sort((a, b) => b[1] - a[1]).slice(0, 12).map(a => ({ id: a[0], s: a[1] }))
    Component.onCompleted: Usage.count(true)

    Group {
        Item {
            width: parent.width
            height: 214
            Label { x: 10; y: 12; text: root.back ? Qt.formatDate(new Date(root.day + "T12:00"), "dddd, d MMMM") : "Today"; size: 13; color: Theme.soft }
            Label { x: 10; y: 34; text: Usage.words(Usage.sum(root.day)); size: 24; strong: true }
            Row {
                anchors { right: parent.right; rightMargin: 10; bottom: parent.bottom; bottomMargin: 8 }
                spacing: 8
                Repeater {
                    model: root.week
                    Item {
                        id: one
                        required property var modelData
                        readonly property bool on: root.back === modelData.back
                        readonly property int lit: Math.round(Usage.sum(modelData.key) / root.most * 15)
                        width: 44
                        height: 190
                        // Three dots wide, and as tall as the day was long
                        Grid {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 6
                            columns: 3
                            spacing: 4
                            Repeater {
                                model: 45
                                Rectangle {
                                    required property int index
                                    readonly property int up: 15 - Math.floor(index / 3)
                                    width: 6; height: 6; radius: 3
                                    color: up > one.lit ? Qt.alpha(Theme.ink, 0.1) : up === one.lit && one.on ? Theme.second : Qt.alpha(Theme.ink, one.on ? 1 : over.hovered ? 0.75 : 0.45)
                                }
                            }
                        }
                        Label { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom } text: one.modelData.name; size: 12; strong: one.on; color: one.on ? Theme.ink : Theme.soft }
                        HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: root.back = one.modelData.back }
                    }
                }
            }
        }
    }
    Group {
        title: "Apps"
        Label { x: 10; visible: !root.apps.length; height: 40; verticalAlignment: Text.AlignVCenter; text: "Nothing yet"; color: Theme.soft }
        Repeater {
            model: root.apps
            Item {
                id: app
                required property var modelData
                readonly property var entry: Apps.entry(modelData.id)
                width: parent?.width ?? 0
                height: 52
                Image { x: 8; anchors.verticalCenter: parent.verticalCenter; width: 28; height: 28; source: Apps.icon(app.modelData.id); sourceSize: Qt.size(56, 56) }
                Label { x: 50; y: 9; width: parent.width - 200; text: app.entry?.name || app.modelData.id; strong: true }
                Label { anchors { right: parent.right; rightMargin: 10 } y: 9; text: Usage.words(app.modelData.s); size: 13; color: Theme.soft }
                DotBar { x: 50; y: 35; columns: Math.floor((parent.width - 60) / pitch); pitch: 6; dot: 4; value: app.modelData.s / root.apps[0].s; last: Theme.second }
            }
        }
    }
    Group {
        Line { name: "Record screen time"; Flip { setting: "screenTime" } }
        Line { name: "Recorded days"; Pick { anchors.verticalCenter: parent.verticalCenter; text: "Clear"; bad: true; onTapped: Usage.clear() } }
    }
}
