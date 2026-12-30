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
    // Its card
    Ground {
        id: card
        width: parent.width
        height: 208
        tone: root.it?.color ?? ""
        Face { id: face; x: 30; anchors.verticalCenter: parent.verticalCenter; size: 112; icon: root.it?.icon ?? ""; name: root.it?.name ?? "" }
        Column {
            x: 170
            width: parent.width - x - buttons.width - 54
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            Label { width: parent.width; text: root.it?.name ?? ""; size: 32; strong: true; value: false; color: card.ink }
            Label { width: parent.width; text: root.it?.text ?? ""; size: 15; value: false; wrapMode: Text.Wrap; maximumLineCount: 2; color: Qt.alpha(card.ink, 0.84) }
            Row { spacing: 6; Label { visible: text !== ""; text: root.it?.maker ?? ""; size: 13; value: false; color: Qt.alpha(card.ink, 0.7) } Icon { visible: root.it?.checked ?? false; anchors.verticalCenter: parent.verticalCenter; path: Icons.check; size: 14; color: card.ink } }
        }
        Row {
            id: buttons
            anchors { right: parent.right; rightMargin: 30; verticalCenter: parent.verticalCenter }
            spacing: 8
            Rectangle { visible: root.from !== null && Store.has(root.from) && !Store.jobs[root.from.kind + ":" + root.from.id]; width: 40; height: 40; radius: Theme.knob(40); color: Qt.alpha(card.ink, bin.hovered ? 0.3 : 0.16); Icon { anchors.centerIn: parent; path: Icons.bin; size: 18; color: card.ink } HoverHandler { id: bin; cursorShape: Qt.PointingHandCursor } TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: Store.drop(root.it.name, root.from) } }
            Get { large: true; name: root.it?.name ?? ""; from: root.from; on: card.ink; under: card.face }
        }
    }
    // The facts, side by side
    Row {
        id: facts
        width: parent.width
        readonly property var all: [["Download", !Store.facts ? "…" : /^\d+$/.test(Store.facts.size) ? Files.size(Number(Store.facts.size)) : Store.facts.size], ["Version", (root.from?.version || root.it?.version || "").replace(/^\d+:/, "")], ["Updated", root.it?.date ? Qt.formatDate(new Date(root.it.date * 1000), "d MMM yyyy") : ""], ["License", /proprietary/i.test(root.it?.license ?? "") ? "Not open source" : (root.it?.license ?? "").split(/ (?:AND|OR) /)[0]]].filter(f => f[1])
        Repeater {
            model: facts.all
            Item {
                id: fact
                required property var modelData
                required property int index
                width: facts.width / facts.all.length
                height: 52
                Rectangle { visible: fact.index > 0; width: 1; height: 36; anchors.verticalCenter: parent.verticalCenter; color: Theme.raised }
                Column { x: fact.index ? 22 : 4; width: parent.width - x - 10; anchors.verticalCenter: parent.verticalCenter; spacing: 3; Label { text: fact.modelData[0]; size: 12; color: Theme.soft } Label { width: parent.width; text: fact.modelData[1] || " "; size: 17; strong: true; value: false } }
            }
        }
    }
    // Where to get it from, when there is more than one place
    Tabs { visible: (root.it?.from.length ?? 0) > 1; width: 260; names: root.it?.from.map(f => root.names[f.kind]) ?? []; current: Store.source; onPicked: index => Store.pick(index) }
    ListView {
        id: shots
        visible: count > 0
        width: parent.width
        height: 360
        orientation: ListView.Horizontal
        spacing: 12
        clip: true
        rebound: Settle {}
        model: root.it?.shots ?? []
        delegate: Rectangle {
            id: frame
            required property string modelData
            width: shot.status === Image.Ready ? Math.min(shots.width, Math.round(360 * shot.implicitWidth / shot.implicitHeight)) : 560
            height: 360
            radius: Theme.pic(18)
            color: Theme.card
            clip: true
            Behavior on width { NumberAnimation { duration: Theme.t(260); easing.type: Easing.OutQuint } }
            Image { id: shot; anchors.fill: parent; source: frame.modelData; sourceSize.height: 720; fillMode: Image.PreserveAspectFit; asynchronous: true; cache: false; opacity: status === Image.Ready ? 1 : 0; Fade on opacity { come: 260 } }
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
            Column {
                visible: (Store.facts?.may.length ?? 0) > 0
                width: parent.width
                spacing: 5
                Label { text: "This app may"; size: 12; color: Theme.soft }
                Repeater { model: Store.facts?.may ?? []; Label { required property string modelData; width: parent.width; text: modelData; value: false; wrapMode: Text.Wrap; maximumLineCount: 3 } }
            }
            Label { visible: root.from?.kind === "apt"; width: parent.width; text: "Packages from Ubuntu may do everything you may do."; size: 12; color: Theme.soft; wrapMode: Text.Wrap; maximumLineCount: 3 }
            Pick { visible: !!root.it?.home; text: "Website"; icon: Icons.globe; onTapped: Launch.app(["xdg-open", root.it.home], "", "") }
        }
    }
}
