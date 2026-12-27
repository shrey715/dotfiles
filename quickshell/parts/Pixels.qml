import QtQuick

// A few pixels of a picture, each as a large dot.
ShaderEffect {
    property alias picture: image.source
    property real cells: 17
    property point from
    property point part
    readonly property real wide: width
    property var source: image
    Image { id: image; visible: false; smooth: false }
    fragmentShader: Qt.resolvedUrl("pixels.frag.qsb")
}
