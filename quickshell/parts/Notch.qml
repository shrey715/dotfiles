import QtQuick
import QtQuick.Shapes
import qs

// A shape that hangs from an edge of the screen and grows into a panel.
// Its size follows bodyWidth and bodyHeight, and what is inside is cut off at its sides.
Item {
    id: root

    property real bodyWidth: 100
    property real bodyHeight: Theme.bar
    property real corner: 16
    property bool below: false          // hangs from the bottom edge instead
    property real glass: 1              // less than 1 lets the wallpaper through
    property bool quick: false          // for small changes, such as a longer window name
    default property alias content: inside.data

    readonly property real ear: Theme.ear

    width: bodyWidth
    height: bodyHeight

    // A panel that closes is empty before it shrinks, so nothing sticks out of its corners.
    Behavior on width {
        id: broad
        SequentialAnimation {
            PauseAnimation { duration: broad.targetValue < root.width - 40 && root.height > Theme.bar + 40 ? 80 : 0 }
            NumberAnimation { duration: root.quick ? 220 : Theme.slow; easing.type: Easing.OutQuint }
        }
    }
    Behavior on height {
        id: tall
        SequentialAnimation {
            PauseAnimation { duration: tall.targetValue < root.height - 40 ? 80 : 0 }
            NumberAnimation { duration: root.quick ? 220 : Theme.slow; easing.type: Easing.OutQuint }
        }
    }
    Behavior on glass { NumberAnimation { duration: 240 } }
    Behavior on corner { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutQuint } }

    Shape {
        width: root.width
        height: root.height
        preferredRendererType: Shape.CurveRenderer
        transform: Scale { yScale: root.below ? -1 : 1; origin.y: root.height / 2 }

        ShapePath {
            strokeWidth: Theme.hair > 0 ? Theme.hair : -1
            strokeColor: Theme.line
            fillColor: Qt.alpha(Theme.ground, root.glass)
            startX: -root.earNow; startY: Theme.hair > 0 ? -2 : 0
            PathLine { x: -root.earNow; y: 0 }
            PathArc { relativeX: root.earNow; relativeY: root.earNow; radiusX: root.earNow; radiusY: root.earNow }
            PathLine { x: 0; y: root.height - root.cornerNow }
            PathArc { relativeX: root.cornerNow; relativeY: root.cornerNow; radiusX: root.cornerNow; radiusY: root.cornerNow; direction: PathArc.Counterclockwise }
            PathLine { x: root.width - root.cornerNow; y: root.height }
            PathArc { relativeX: root.cornerNow; relativeY: -root.cornerNow; radiusX: root.cornerNow; radiusY: root.cornerNow; direction: PathArc.Counterclockwise }
            PathLine { x: root.width; y: root.earNow }
            PathArc { relativeX: root.earNow; relativeY: -root.earNow; radiusX: root.earNow; radiusY: root.earNow }
            PathLine { x: root.width + root.earNow; y: Theme.hair > 0 ? -2 : 0 }
            PathLine { x: -root.earNow; y: Theme.hair > 0 ? -2 : 0 }
        }
    }
    readonly property real cornerNow: Math.min(Theme.r(corner), height / 2)
    readonly property real earNow: Math.min(Theme.r(ear), height / 2)

    Item { id: inside; anchors.fill: parent; clip: true }
}
