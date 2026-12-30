import QtQuick
import qs
import qs.parts
import qs.services

// An app by its picture, with what it is below
Item {
    id: root
    property var it: null
    property string head: ""
    height: 320
    Ground {
        id: card
        width: parent.width
        height: 246
        tone: root.it?.color ?? ""
        Label { visible: root.head !== ""; x: 22; y: 18; text: root.head; size: 14; strong: true; color: card.ink }
        Image {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
            // It stands on the lower edge of the card, as on a table.
            readonly property real tall: root.head ? 190 : 210
            width: Math.min(parent.width - 56, tall * 1.7)
            height: Math.min(tall, width * (implicitHeight || 10) / (implicitWidth || 16))
            source: root.it?.shots[0] ?? ""
            sourceSize.width: 900
            fillMode: Image.PreserveAspectCrop
            verticalAlignment: Image.AlignTop
            asynchronous: true
            cache: false
            opacity: status === Image.Ready ? 1 : 0
            Fade on opacity { come: 320 }
            transform: Translate { y: over.hovered ? -5 : 0; Behavior on y { NumberAnimation { duration: Theme.t(320); easing.type: Easing.OutQuint } } }
        }
        HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
        TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: Store.show(root.it) }
    }
    Lockup { visible: root.it !== null; y: 250; width: parent.width; it: root.it ?? ({ name: "", text: "", icon: "", from: [null] }) }
}
