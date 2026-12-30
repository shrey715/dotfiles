pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Widgets
import qs
import qs.parts
import qs.services

// Files kept close, and the devices they can go to.
Item {
    id: root
    implicitWidth: files.width + (Phones.near.length ? devices.width + 10 : 0)
    implicitHeight: 178
    width: implicitWidth
    height: implicitHeight
    Component.onCompleted: { Shelf.look(); Phones.refresh(); }

    Rectangle {
        id: files
        width: 400
        height: parent.height
        radius: Theme.round
        color: here.containsDrag ? Theme.raised : Theme.card
        border { width: here.containsDrag ? 2 : Theme.hair; color: here.containsDrag ? Theme.second : Theme.line }
        Behavior on color { ColorAnimation { duration: Theme.fast } }
        DropArea {
            id: here
            anchors.fill: parent
            keys: ["text/uri-list"]
            enabled: !Shelf.leaving
            onEntered: Shelf.coming = true
            onExited: Shelf.coming = false
            onDropped: drop => { drop.accept(Qt.CopyAction); Shelf.add(drop.urls); Shelf.coming = false; }
        }
        Title { x: 18; y: 15; text: "File shelf"; color: Theme.soft }
        Row {
            anchors { right: parent.right; rightMargin: 12 }
            y: 10
            spacing: 6
            visible: Shelf.files.length > 0
            Pick { text: "Copy"; onTapped: Shelf.copy() }
            Pick { text: "Clear"; bad: true; onTapped: Shelf.clear() }
        }
        Label { anchors.centerIn: parent; anchors.verticalCenterOffset: 14; visible: !Shelf.files.length; text: "Drop files here"; color: Theme.soft }
        ListView {
            id: view
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 12; rightMargin: 12; bottomMargin: 10 }
            height: 116
            orientation: ListView.Horizontal
            clip: true
            spacing: 4
            rebound: Settle {}
            // The files are dragged, not the list. The wheel goes along it.
            interactive: false
            WheelHandler { onWheel: event => view.contentX = Math.max(0, Math.min(Math.max(0, view.contentWidth - view.width), view.contentX - (event.angleDelta.y || event.angleDelta.x))) }
            Behavior on contentX { NumberAnimation { duration: Theme.t(160); easing.type: Easing.OutCubic } }
            model: ScriptModel { values: Shelf.files }
            add: Transition { NumberAnimation { properties: "opacity,scale"; from: 0; to: 1; duration: Theme.t(220); easing.type: Easing.OutCubic } }
            displaced: Transition { NumberAnimation { property: "x"; duration: Theme.t(220); easing.type: Easing.OutCubic } }
            delegate: Rectangle {
                id: one
                required property string modelData
                readonly property string name: modelData.split("/").pop()
                width: 92
                height: view.height
                radius: Theme.row(15)
                color: over.hovered ? Theme.raised : "transparent"
                opacity: hold.active ? 0.4 : 1
                Item {
                    id: face
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 10
                    width: 64
                    height: 64
                    ClippingRectangle { opacity: shot.status === Image.Ready ? 1 : 0; anchors.fill: parent; radius: Theme.pic(11); color: "transparent"; Image { id: shot; anchors.fill: parent; source: Shelf.photo(one.modelData) ? Shelf.address(one.modelData) : ""; sourceSize: Qt.size(128, 128); fillMode: Image.PreserveAspectCrop; asynchronous: true } }
                    IconImage { visible: shot.status !== Image.Ready; anchors.centerIn: parent; implicitSize: 52; source: Shelf.sign(one.modelData) }
                }
                Label { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 10 } width: Math.min(implicitWidth, parent.width - 10); text: one.name; elide: Text.ElideMiddle; size: 12 }
                Button { anchors { right: parent.right; top: parent.top; margins: 4 } size: 22; icon: Icons.close; opacity: over.hovered && !hold.active ? 1 : 0; visible: opacity > 0; onTapped: Shelf.drop(one.modelData); Fade on opacity {} }
                HoverHandler { id: over; cursorShape: Qt.OpenHandCursor }
                TapHandler { gesturePolicy: TapHandler.DragThreshold; onTapped: { Ui.close(); Launch.file(one.modelData); } }
                // Out to another app. Its picture goes along with the pointer.
                Drag.dragType: Drag.Automatic
                Drag.supportedActions: Qt.CopyAction
                Drag.mimeData: ({ "text/uri-list": Shelf.address(one.modelData) + "\r\n" })
                Drag.hotSpot: Qt.point(32, 32)
                Drag.onDragFinished: { Shelf.leaving = false; Ui.close(); }
                DragHandler {
                    id: hold
                    target: null
                    dragThreshold: 8
                    onActiveChanged: if (active) face.grabToImage(result => { one.Drag.imageSource = result.url; Shelf.leaving = true; one.Drag.active = true; }); else one.Drag.active = false
                }
            }
        }
    }

    Column {
        id: devices
        anchors { left: files.right; leftMargin: 10 }
        width: 170
        height: parent.height
        spacing: 8
        Repeater {
            model: ScriptModel { values: Phones.near.slice(0, 2); objectProp: "id" }
            Rectangle {
                id: device
                required property var modelData
                width: devices.width
                height: (root.height - (Math.min(2, Phones.near.length) - 1) * 8) / Math.max(1, Math.min(2, Phones.near.length))
                radius: Theme.round
                color: to.containsDrag ? Theme.accent : touch.hovered && Shelf.files.length ? Theme.raised : Theme.card
                border { width: Theme.hair; color: Theme.line }
                Behavior on color { ColorAnimation { duration: Theme.fast } }
                readonly property color face: to.containsDrag ? Theme.over(Theme.accent) : Theme.ink
                Column {
                    anchors.centerIn: parent
                    width: parent.width - 24
                    spacing: 6
                    Icon { anchors.horizontalCenter: parent.horizontalCenter; path: Phones.icon(device.modelData); size: 24; color: device.face }
                    Label { anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(implicitWidth, parent.width); text: device.modelData.name; strong: true; size: 13; color: device.face }
                    Label { anchors.horizontalCenter: parent.horizontalCenter; text: Shelf.files.length && !Shelf.coming ? "Send all" : "Drop to send"; size: 12; color: to.containsDrag ? device.face : Theme.soft }
                }
                DropArea { id: to; anchors.fill: parent; keys: ["text/uri-list"]; onEntered: Shelf.coming = true; onExited: Shelf.coming = false; onDropped: drop => { drop.accept(Qt.CopyAction); Shelf.give(drop.urls, device.modelData); Shelf.coming = false; } }
                HoverHandler { id: touch; enabled: Shelf.files.length > 0; cursorShape: Qt.PointingHandCursor }
                TapHandler { enabled: Shelf.files.length > 0; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: { Phones.hand(Shelf.files.map(Shelf.address), device.modelData); Ui.close(); } }
            }
        }
    }
}
