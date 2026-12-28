pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs
import qs.parts
import qs.services
import qs.widgets

// Behind the clock: music, notifications and the month.
Column {
    id: root
    width: Theme.panel
    spacing: Theme.gap
    move: Transition { NumberAnimation { property: "y"; duration: 300; easing.type: Easing.OutCubic } }

    Rectangle {
        width: parent.width
        height: !Media.player ? 0 : (Media.playing ? 148 : 92) + (Lyrics.there ? 88 : 0)
        visible: height > 0
        opacity: Media.player ? 1 : 0
        radius: Theme.round
        color: Theme.card; border { width: Theme.hair; color: Theme.line }
        clip: true
        Behavior on height { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 200 } }
        Player { width: parent.width; height: 92 }
        Verse { x: 12; y: 92; width: parent.width - 24; opacity: Lyrics.there ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 240 } } }
        Spectre { anchors.horizontalCenter: parent.horizontalCenter; y: Lyrics.there ? 182 : 94; columns: 49; rows: 6; opacity: Media.playing ? 1 : 0; watching: Media.playing; Behavior on opacity { NumberAnimation { duration: 240 } } }
    }

    Item {
        width: parent.width
        height: 34
        Title { x: 6; anchors.verticalCenter: parent.verticalCenter; text: "Notifications"; color: Theme.soft }
        Row {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: 6
            Label { anchors.verticalCenter: parent.verticalCenter; visible: text !== ""; text: Notifs.said; size: 13; color: Theme.soft }
            Button { size: 34; icon: Icons.close; opacity: Notifs.list.length ? 1 : 0; visible: opacity > 0; onTapped: Notifs.clear(); Behavior on opacity { NumberAnimation { duration: 180 } } }
            Button { size: 34; icon: Notifs.quiet ? Icons.bellOff : Icons.bell; on: Notifs.quiet; onTapped: Notifs.hush(!Notifs.quiet, 0) }
        }
    }

    // How long it stays quiet
    Item {
        id: spans
        property string chosen: ""
        readonly property bool open: Notifs.asked
        width: parent.width
        height: open ? 32 : 0
        visible: height > 0
        clip: true
        onOpenChanged: chosen = ""
        Behavior on height { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        Row {
            spacing: 6
            Repeater {
                model: [...Prefs.now.quietTimes, -1, 0]
                Pick {
                    required property int modelData
                    text: modelData < 0 ? "Until " + Prefs.clock(Notifs.next(Prefs.now.quietMorning, new Date())) : modelData ? Notifs.lasting(modelData) : "No limit"
                    on: spans.chosen ? spans.chosen === String(modelData) : !modelData && !Notifs.until
                    onTapped: { spans.chosen = String(modelData); Notifs.pause(modelData); }
                }
            }
        }
    }

    ListView {
        id: list
        width: parent.width
        height: Math.min(250, contentHeight)
        visible: height > 0
        clip: true
        spacing: 8
        boundsBehavior: Flickable.StopAtBounds
        Behavior on height { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }

        model: ScriptModel { values: Notifs.list }
        add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 240 } NumberAnimation { property: "y"; from: -40; duration: 300; easing.type: Easing.OutCubic } }
        remove: Transition { NumberAnimation { property: "x"; to: 90; duration: 220; easing.type: Easing.InCubic } NumberAnimation { property: "opacity"; to: 0; duration: 200 } }
        displaced: Transition { NumberAnimation { properties: "x,y"; duration: 300; easing.type: Easing.OutCubic } NumberAnimation { property: "opacity"; to: 1; duration: 120 } }

        delegate: Rectangle {
            required property Notification modelData
            width: list.width
            height: one.implicitHeight
            radius: Theme.round
            color: Theme.card; border { width: Theme.hair; color: Theme.line }
            Notice { id: one; anchors.fill: parent; it: parent.modelData; brief: true }
        }
    }

    Tabs { width: parent.width; names: ["Calendar", "Clocks"]; current: Ui.side; marks: [false, Clocks.timers.length > 0 || Clocks.alarms.some(a => a.on)]; onPicked: index => Ui.side = index }
    Sky { visible: Ui.side === 0 && Weather.now !== null }
    MonthCard { visible: Ui.side === 0 }
    DayCard { visible: Ui.side === 0 }
    Loader { active: Ui.side === 1; visible: active; sourceComponent: ClockPanel {} }
}
