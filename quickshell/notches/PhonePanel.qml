pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

// The phone and tablet: battery, ring, files, clipboard, and pairing.
Column {
    id: root
    width: Theme.panel
    spacing: Theme.gap
    Component.onCompleted: Phones.search()

    Repeater {
        model: ScriptModel { values: Phones.list; objectProp: "id" }
        Rectangle {
            id: card
            required property var modelData
            readonly property var it: Phones.list.find(d => d.id === modelData.id) ?? modelData
            readonly property bool low: it.battery >= 0 && it.battery <= 15 && !it.charging
            property bool sure: false
            width: root.width
            height: inner.height + 28
            radius: Theme.round
            color: Theme.card; border { width: Theme.hair; color: Theme.line }
            clip: true
            Behavior on height { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

            Column {
                id: inner
                x: 16
                y: 14
                width: parent.width - 32
                spacing: 12

                Item {
                    width: parent.width
                    height: 38
                    opacity: card.it.here || !card.it.paired ? 1 : 0.5
                    Icon { anchors.verticalCenter: parent.verticalCenter; path: Phones.icon(card.it); size: 22 }
                    Column {
                        x: 34
                        width: parent.width - 34 - charge.width - 10
                        anchors.verticalCenter: parent.verticalCenter
                        Label { width: parent.width; text: card.it.name; strong: true }
                        Swap { width: parent.width; size: 12; color: Theme.soft; words: card.it.asks ? "Pairing request" : card.it.asked ? "Pairing requested" : !card.it.paired ? "Not paired" : !card.it.here ? "Offline" : [card.it.charging ? "Charging" : "", card.it.network && card.it.network !== "Unknown" ? card.it.network : ""].filter(Boolean).join("  ·  ") || "Connected" }
                    }
                    Dots { id: charge; visible: card.it.battery >= 0; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: visible ? card.it.battery + "%" : ""; pitch: 4; dot: 3; unlit: 0; color: card.low ? Theme.alert : Theme.ink }
                }
                DotBar { visible: card.it.battery >= 0; columns: Math.floor(parent.width / pitch); rows: 2; value: card.it.battery / 100; color: card.low ? Theme.alert : Theme.ink; last: Theme.second }
                Label { visible: card.it.asks || card.it.asked; text: card.it.key; size: 19; strong: true }

                Flow {
                    visible: card.it.here
                    width: parent.width
                    spacing: 6
                    Pick { visible: card.it.can.includes("share"); text: "Send files"; icon: Icons.send; onTapped: { Ui.close(); Phones.send(card.it); } }
                    Pick { visible: card.it.can.includes("clipboard"); text: "Clipboard"; icon: Icons.clip; onTapped: { Ui.close(); Phones.clipboard(card.it); } }
                    Pick { visible: card.it.can.includes("sftp"); text: "Files"; icon: Icons.folder; onTapped: { Ui.close(); Phones.browse(card.it); } }
                    Pick { visible: card.it.can.includes("findmyphone"); text: "Ring"; icon: Icons.bell; onTapped: { Ui.close(); Phones.ring(card.it); } }
                    Pick { visible: card.it.can.includes("sms"); text: "Messages"; icon: Icons.mail; onTapped: { Ui.close(); Launch.app(["kdeconnect-sms", "--device", card.it.id], "", ""); } }
                }
                Row {
                    visible: !card.it.paired || card.it.asks
                    spacing: 6
                    Pick { visible: !card.it.asked; text: card.it.asks ? "Accept" : "Pair"; on: true; onTapped: card.it.asks ? Phones.accept(card.it) : Phones.pair(card.it) }
                    Pick { visible: card.it.asks || card.it.asked; text: card.it.asks ? "Decline" : "Cancel"; onTapped: Phones.refuse(card.it) }
                }
            }
        }
    }
    Label { visible: !Phones.list.length; x: 8; text: "No devices"; color: Theme.soft }
    Entry { icon: Icons.cog; name: "KDE Connect"; onTapped: { Ui.close(); Launch.app(["kdeconnect-app"], "", ""); } }
}
