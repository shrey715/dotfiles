import QtQuick
import qs
import qs.parts
import qs.services

// One setting: its name and what it does on the left, what sets it on the right. Pointed at, it can go back to how it was at first.
Item {
    id: root
    property string name
    property string picture
    property string note             // instead of the usual line, such as why it has no effect for now
    property bool idle: false        // it can't be set for now
    default property alias control: side.data
    readonly property var controls: [...side.children].filter(c => c.visible)
    property string setting: controls.find(c => c.setting)?.setting ?? ""
    readonly property string says: note || (Explain.of[setting] ?? "")
    width: parent?.width ?? 0
    height: says ? 54 : 44
    // With only a switch in it, all of the row switches it.
    // It is said by the name of the row.
    onFlipChanged: if (flip) flip.text = Qt.binding(() => root.name)
    readonly property Item flip: controls.length === 1 && controls[0] instanceof Switch ? controls[0] : null
    Rectangle { anchors { fill: parent; leftMargin: -10; rightMargin: -10 } radius: Theme.row(14); color: Theme.raised; opacity: over.hovered && root.flip && !root.idle ? 0.45 : 0; visible: opacity > 0; Fade on opacity {} }
    HoverHandler { id: over }
    TapHandler { enabled: root.flip !== null && !root.idle; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.flip.toggled() }
    Image { id: image; anchors.verticalCenter: parent.verticalCenter; visible: root.picture !== ""; width: visible ? 26 : 0; height: 26; source: root.picture; sourceSize: Qt.size(52, 52) }
    Column {
        x: root.picture ? 38 : 0
        width: root.width - x - side.width - 48
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1
        Label { width: parent.width; text: root.name; opacity: root.idle ? 0.5 : 1; value: false }
        Label { width: parent.width; visible: text !== ""; text: root.says; size: 12; color: Theme.soft; value: false }
    }
    Undo { anchors { right: side.left; rightMargin: 8; verticalCenter: parent.verticalCenter } setting: root.setting; shown: over.hovered }
    component Undo: Button {
        property string setting
        property bool shown
        size: 26
        icon.name: Icons.undo
        opacity: shown && setting !== "" && Prefs.changed([setting]) ? 1 : 0
        visible: opacity > 0
        Fade on opacity {}
        onClicked: Prefs.reset([setting])
    }
    Row { id: side; anchors.right: parent.right; height: parent.height; spacing: 6; enabled: !root.idle; opacity: root.idle ? 0.4 : 1; Fade on opacity {} }
}
