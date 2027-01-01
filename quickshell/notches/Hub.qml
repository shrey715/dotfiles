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
    readonly property bool past: Ui.past && Prefs.now.noticePast
    Component.onDestruction: Ui.past = false
    width: Theme.panel
    spacing: Theme.gap
    move: Transition { NumberAnimation { property: "y"; duration: Theme.t(300); easing.type: Easing.OutCubic } }

    Rectangle {
        width: parent.width
        height: !Media.player || root.past ? 0 : (Media.playing ? 148 : 92) + (Lyrics.there ? 88 : 0)
        visible: height > 0
        opacity: Media.player && !root.past ? 1 : 0
        radius: Theme.round
        color: Theme.card; border { width: Theme.hair; color: Theme.line }
        clip: true
        Glide on height { time: 0.26 }
        Fade on opacity { come: 200 }
        Player { width: parent.width; height: 92 }
        Verse { x: 12; y: 92; width: parent.width - 24; opacity: Lyrics.there ? 1 : 0; Fade on opacity { come: 200 } }
        Spectre { anchors.horizontalCenter: parent.horizontalCenter; y: Lyrics.there ? 182 : 94; columns: 49; rows: 6; opacity: Media.playing ? 1 : 0; watching: Media.playing; Fade on opacity { come: 200 } }
    }

    Item {
        width: parent.width
        height: 34
        Button { id: back; visible: root.past; anchors.verticalCenter: parent.verticalCenter; size: 34; icon.name: Icons.back; text: "Back"; onClicked: Ui.past = false }
        Title { x: root.past ? 44 : 6; anchors.verticalCenter: parent.verticalCenter; text: root.past ? "History" : "Notifications"; color: Theme.soft }
        Row {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: 6
            Label { anchors.verticalCenter: parent.verticalCenter; visible: text !== "" && !Undo.last && !root.past; text: Notifs.said; size: 13; color: Theme.soft }
            Back { brief: true; anchors.verticalCenter: parent.verticalCenter }
            Button { size: 34; icon.name: Icons.close; opacity: (root.past ? Past.list : Notifs.list).length ? 1 : 0; visible: opacity > 0; text: "Clear all"; onClicked: root.past ? Past.clear() : Notifs.clear(); Fade on opacity {} }
            Button { visible: Prefs.now.noticePast && !root.past; size: 34; icon.name: Icons.past; onClicked: Ui.past = true }
            Button { visible: !root.past; size: 34; icon.name: Notifs.quiet ? Icons.bellOff : Icons.bell; on: Notifs.quiet; onClicked: Notifs.hush(!Notifs.quiet, 0) }
        }
    }

    // How long it stays quiet
    Item {
        id: spans
        property string chosen: ""
        readonly property bool open: Notifs.asked && !root.past
        width: parent.width
        height: open ? 32 : 0
        visible: height > 0
        clip: true
        onOpenChanged: chosen = ""
        Glide on height {}
        Row {
            spacing: 6
            Repeater {
                model: [...Prefs.now.quietTimes, -1, 0]
                Pick {
                    required property int modelData
                    text: modelData < 0 ? "Until " + Prefs.clock(Notifs.next(Prefs.now.quietMorning, new Date())) : modelData ? Notifs.lasting(modelData) : "No limit"
                    on: spans.chosen ? spans.chosen === String(modelData) : !modelData && !Notifs.until
                    onClicked: { spans.chosen = String(modelData); Notifs.pause(modelData); }
                }
            }
        }
    }

    ListView {
        id: list
        Free { view: list }
        width: parent.width
        height: root.past ? 0 : Math.min(250, contentHeight)
        visible: height > 0
        clip: true
        spacing: 8
        rebound: Settle {}
        Glide on height { time: 0.26 }

        model: ScriptModel { values: Notifs.list }
        add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.t(240) } NumberAnimation { property: "y"; from: -40; duration: Theme.t(300); easing.type: Easing.OutCubic } }
        remove: Transition { NumberAnimation { property: "x"; to: 90; duration: Theme.t(220); easing.type: Easing.InCubic } NumberAnimation { property: "opacity"; to: 0; duration: Theme.t(200) } }
        displaced: Transition { NumberAnimation { properties: "x,y"; duration: Theme.t(300); easing.type: Easing.OutCubic } NumberAnimation { property: "opacity"; to: 1; duration: Theme.t(120) } }

        delegate: Rectangle {
            required property Notification modelData
            width: list.width
            height: one.implicitHeight
            radius: Theme.round
            color: Theme.card; border { width: Theme.hair; color: Theme.line }
            transform: Translate { x: one.slide }
            Notice { id: one; anchors.fill: parent; it: parent.modelData; brief: true }
        }
    }

    Loader {
        active: root.past
        visible: active
        width: parent.width
        sourceComponent: Item {
            implicitHeight: Past.list.length ? Math.min(560, all.contentHeight) : 120
            Glide on implicitHeight { time: 0.26 }
            PastList { id: all; anchors.fill: parent }
            Label { anchors.centerIn: parent; visible: !Past.list.length; text: "No notifications in the last 24 hours"; color: Theme.soft }
        }
    }
    Sky { visible: Weather.now !== null && !root.past }
    MonthCard { visible: !root.past }
    DayCard { visible: !root.past }
}
