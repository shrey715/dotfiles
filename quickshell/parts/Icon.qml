import QtQuick
import QtQuick.Shapes
import qs

Item {
    id: root
    property string path
    property color color: Theme.ink
    property real size: 18
    property real line: 1.7
    property bool filled: false

    implicitWidth: size
    implicitHeight: size

    Shape {
        width: 20
        height: 20
        scale: root.size / 20
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: root.filled ? 1 : root.line
            strokeColor: root.color
            fillColor: root.filled ? root.color : "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: root.path }
        }
    }
}
