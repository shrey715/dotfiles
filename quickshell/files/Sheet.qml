import QtQuick
import qs
import qs.parts

// A question over the window it belongs to. Escape or a click beside it goes back.
Item {
    id: root
    property bool on: false
    property real wide: 440
    property alias body: body
    property alias f: body.f
    property alias icon: body.icon
    property alias title: body.title
    property alias note: body.note
    property alias yes: body.yes
    property alias no: body.no
    property alias bad: body.bad
    property alias good: body.good
    property alias also: body.also
    property alias bare: body.bare
    property alias corner: body.corner
    default property alias inner: body.inner
    signal accepted
    signal gone
    anchors.fill: parent
    z: 50
    visible: card.opacity > 0
    function close(): void { on = false; gone(); }
    onOnChanged: if (on) body.forceActiveFocus()
    Rectangle { anchors.fill: parent; color: "#000000"; opacity: card.opacity * 0.45 }
    MouseArea { anchors.fill: parent; enabled: root.on; hoverEnabled: true; acceptedButtons: Qt.AllButtons; onPressed: root.close(); onWheel: wheel => wheel.accepted = true }
    Rectangle {
        id: card
        x: (parent.width - width) / 2
        // A little above the middle, and it settles in from below.
        y: Math.max(12, (parent.height - height) * 0.42) + rise
        property real rise: root.on ? 0 : 14
        width: Math.min(root.wide, parent.width - 40)
        height: body.height
        radius: Theme.r(22)
        color: Theme.ground
        border { width: Theme.hair || 1; color: Theme.hair ? Theme.line : Theme.raised }
        opacity: root.on ? 1 : 0
        enabled: root.on
        Fade on opacity {}
        Glide on rise {}
        MouseArea { anchors.fill: parent }
        SheetBody { id: body; width: parent.width; onAccepted: root.accepted(); onGone: root.close() }
    }
    Shortcut { sequence: "Escape"; enabled: root.on; onActivated: root.close() }
}
