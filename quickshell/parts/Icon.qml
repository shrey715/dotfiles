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
    property bool lit: false       // it stands for what is chosen: its shape is filled softly

    implicitWidth: size
    implicitHeight: size

    // By itself, because a line doesn't always follow its color when its filling changes with it.
    Loader {
        active: root.lit
        sourceComponent: Shape { width: 20; height: 20; scale: root.size / 20; transformOrigin: Item.TopLeft; preferredRendererType: Shape.CurveRenderer; ShapePath { strokeWidth: -1; fillColor: Qt.alpha(root.color, 0.35); PathSvg { path: root.path } } }
    }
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
