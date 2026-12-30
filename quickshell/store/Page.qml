pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

// One app: what it is, how it looks, and what it may do
Column {
    id: root
    property var it: null
    readonly property var from: it?.from[Store.source] ?? null
    readonly property var names: ({ flatpak: "Flathub", apt: "Ubuntu" })
    spacing: 26
    Item {
        width: parent.width
        height: 96
        Face { id: face; size: 96; icon: root.it?.icon ?? ""; name: root.it?.name ?? "" }
        Column {
            x: 118
            width: parent.width - x - buttons.width - 20
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            Label { width: parent.width; text: root.it?.name ?? ""; size: 26; strong: true; value: false }
            Label { width: parent.width; text: root.it?.text ?? ""; size: 14; color: Theme.soft; value: false; wrapMode: Text.Wrap; maximumLineCount: 2 }
            Label { width: parent.width; visible: text !== ""; text: root.it?.maker ?? ""; size: 13; color: Theme.soft; value: false }
        }
        Row {
            id: buttons
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: 8
            Button { visible: root.from !== null && Store.has(root.from) && !Store.jobs[root.from.kind + ":" + root.from.id]; size: 40; icon: Icons.bin; onTapped: Store.drop(root.it.name, root.from) }
            Get { large: true; name: root.it?.name ?? ""; from: root.from }
        }
    }
    // Where to get it from, when there is more than one place
    Tabs { visible: (root.it?.from.length ?? 0) > 1; width: 260; names: root.it?.from.map(f => root.names[f.kind]) ?? []; current: Store.source; onPicked: index => Store.pick(index) }
    ListView {
        id: shots
        visible: count > 0
        width: parent.width
        height: 300
        orientation: ListView.Horizontal
        spacing: 12
        clip: true
        rebound: Settle {}
        model: root.it?.shots ?? []
        delegate: Rectangle {
            id: frame
            required property string modelData
            width: shot.status === Image.Ready ? Math.min(shots.width, Math.round(300 * shot.implicitWidth / shot.implicitHeight)) : 460
            height: 300
            radius: Theme.pic(18)
            color: Theme.card
            clip: true
            Behavior on width { NumberAnimation { duration: Theme.t(260); easing.type: Easing.OutQuint } }
            Image { id: shot; anchors.fill: parent; source: frame.modelData; sourceSize.height: 600; fillMode: Image.PreserveAspectFit; asynchronous: true; opacity: status === Image.Ready ? 1 : 0; Fade on opacity { come: 260 } }
        }
        WheelHandler { onWheel: event => { const d = event.angleDelta.x || (event.modifiers & Qt.ShiftModifier ? event.angleDelta.y : 0); if (d) shots.contentX = Math.max(0, Math.min(shots.contentWidth - shots.width, shots.contentX - d)); else event.accepted = false; } }
    }
    Row {
        width: parent.width
        spacing: 40
        Column {
            width: parent.width - 290
            spacing: 10
            Label { width: parent.width; text: Store.facts?.text ?? ""; opacity: Store.facts ? 1 : 0; Fade on opacity { come: 260 } wrapMode: Text.Wrap; maximumLineCount: 200; elide: Text.ElideNone; lineHeight: 1.3; value: false }
        }
        Column {
            width: 250
            spacing: 14
            component Fact: Column { id: fact; property string name; property string value; visible: value !== ""; width: parent.width; spacing: 2; Label { text: fact.name; size: 12; color: Theme.soft } Label { width: parent.width; text: fact.value; size: 13; value: false; wrapMode: Text.Wrap; maximumLineCount: 3 } }
            Fact { name: "Version"; value: root.from?.version || root.it?.version || "" }
            Fact { name: "Download"; value: { const s = Store.facts?.size ?? ""; return /^\d+$/.test(s) ? Files.size(Number(s)) : s; } }
            Fact { name: "Updated"; value: root.it?.date ? Qt.formatDate(new Date(root.it.date * 1000), "d MMMM yyyy") : "" }
            Fact { name: "License"; value: (root.it?.license ?? "").replace(/LicenseRef-proprietary.*/, "Not open source") }
            Column {
                visible: (Store.facts?.may.length ?? 0) > 0
                width: parent.width
                spacing: 5
                Label { text: "This app may"; size: 12; color: Theme.soft }
                Repeater { model: Store.facts?.may ?? []; Label { required property string modelData; width: parent.width; text: modelData; size: 13; value: false; wrapMode: Text.Wrap; maximumLineCount: 3 } }
            }
            Label { visible: root.from?.kind === "apt"; width: parent.width; text: "Packages from Ubuntu may do everything you may do."; size: 12; color: Theme.soft; wrapMode: Text.Wrap; maximumLineCount: 3 }
            Pick { visible: !!root.it?.home; text: "Website"; icon: Icons.globe; onTapped: Launch.app(["xdg-open", root.it.home], "", "") }
        }
    }
}
