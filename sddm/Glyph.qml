import QtQuick
import QtQuick.Shapes

Item {
    id: root
    property string path
    property color color: "#f4f4f2"
    property real size: 18
    width: size
    height: size
    Shape {
        width: 20
        height: 20
        scale: root.size / 20
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeWidth: 1.7; strokeColor: root.color; fillColor: "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin; PathSvg { path: root.path } }
    }
}
