import QtQuick
import qs
import qs.parts
import qs.services

// A quote, as large as there is room for it. A click brings another one.
Item {
    id: root
    required property Item tile
    property bool counted: false
    readonly property bool live: tile.live
    onLiveChanged: count(live)
    Component.onCompleted: count(live)
    Component.onDestruction: count(false)
    function count(on: bool): void { if (on !== counted) { counted = on; Quotes.watchers += on ? 1 : -1; } }

    Column {
        id: said
        x: 26
        width: parent.width - 52
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10
        opacity: fade.opacity
        Text {
            readonly property int most: root.height - 40 - (who.visible ? who.height + 10 : 0)
            width: parent.width
            height: Math.min(most, implicitHeight)
            text: Quotes.text || Quotes.problem || (Quotes.keyed ? "" : "Add a key in Settings")
            textFormat: Text.PlainText
            color: Quotes.text ? Theme.ink : Theme.soft
            wrapMode: Text.WordWrap
            elide: Text.ElideRight
            lineHeight: 1.12
            // Long ones are set smaller.
            readonly property real room: width * most / Math.max(1, text.length)
            font { family: Theme.font; pixelSize: Math.max(13, Math.min(root.tile.tall ? 26 : 21, Math.sqrt(room / 0.72))) }
        }
        Row {
            id: who
            visible: Quotes.text !== "" && Quotes.author !== ""
            spacing: 8
            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 5; height: 5; radius: 2.5; color: Theme.second }
            Label { width: Math.min(implicitWidth, said.width - 13); text: Quotes.author; size: 13; color: Theme.soft }
        }
    }
    // The old one goes before the new one comes.
    Item { id: fade; opacity: 1 }
    Connections { target: Quotes; function onAtChanged(): void { appear.restart(); } }
    NumberAnimation { id: appear; target: fade; property: "opacity"; from: 0; to: 1; duration: 420; easing.type: Easing.OutCubic }
    Press { onClicked: if (Quotes.keyed) Quotes.next(true); else Prefs.visit("Personalization") }
}
