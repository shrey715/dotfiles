pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs
import qs.parts

Rectangle {
    id: root

    property color ground: "transparent"
    property color ink: Theme.ink
    property color accent: Theme.accent
    property bool open: false

    signal menuRequested(item: SystemTrayItem)

    visible: SystemTray.items.values.length > 0
    implicitWidth: row.width + 12
    implicitHeight: Theme.bar
    radius: height / 2
    color: ground

    Row {
        id: row
        x: 6
        height: parent.height

        Repeater {
            model: SystemTray.items

            Item {
                id: slot
                required property SystemTrayItem modelData
                readonly property bool calling: modelData.status === Status.NeedsAttention
                readonly property bool out: root.open || calling

                width: out ? 32 : 0
                height: root.height
                opacity: out ? 1 : 0
                scale: out ? 1 : 0.5

                Glide on width {}
                Fade on opacity {}
                Glide on scale { bounce: 0.25 }

                Rectangle {
                    anchors.centerIn: parent
                    width: 28
                    height: 28
                    radius: 14
                    color: Qt.alpha(root.ink, hover.hovered ? 0.14 : 0)
                }
                IconImage {
                    anchors.centerIn: parent
                    implicitSize: 18
                    source: slot.modelData.icon
                }
                Rectangle {
                    x: 21
                    y: 6
                    width: 8
                    height: 8
                    radius: 4
                    visible: slot.calling
                    color: root.accent
                    border { width: 1.5; color: Theme.ground }
                }

                HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                Tip { text: slot.modelData.tooltipTitle || slot.modelData.title || slot.modelData.id }
                WheelHandler { onWheel: event => slot.modelData.scroll(event.angleDelta.y / 120, false) }
                TapHandler {
                    acceptedButtons: Qt.MiddleButton
                    gesturePolicy: TapHandler.ReleaseWithinBounds
                    onTapped: slot.modelData.activate()
                }
                TapHandler {
                    acceptedButtons: Qt.LeftButton
                    gesturePolicy: TapHandler.ReleaseWithinBounds
                    // Many apps only answer to their menu, so that is what a click opens. A middle click opens the app.
                    onTapped: slot.modelData.hasMenu ? slot.showMenu() : slot.modelData.activate()
                }
                TapHandler {
                    acceptedButtons: Qt.RightButton
                    gesturePolicy: TapHandler.ReleaseWithinBounds
                    onTapped: slot.showMenu()
                }

                function showMenu(): void {
                    root.menuRequested(modelData);
                }
            }
        }

        Item {
            width: 26
            height: root.height

            Shape {
                anchors.centerIn: parent
                width: 12
                height: 12
                rotation: root.open ? 180 : 0
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    strokeColor: root.ink
                    strokeWidth: 2
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    joinStyle: ShapePath.RoundJoin
                    PathSvg { path: "M8 2L4 6L8 10" }
                }
                Glide on rotation {}
            }
            Tip { text: root.open ? "Hide tray icons" : "Show tray icons" }
            TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.open = !root.open }
        }
    }
}
