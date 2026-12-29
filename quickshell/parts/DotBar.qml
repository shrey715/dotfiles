import QtQuick
import qs

// A field of dots that fills from the left. It is one piece, drawn by bar.frag.
ShaderEffect {
    id: root
    property var scheme: Theme         // or a desktop tile, which has colors of its own
    property real value: 0
    property real columns: 24
    property real rows: 1
    property real pitch: 7
    property real dot: 5
    readonly property real wide: dot
    property color color: scheme.ink
    property color last: color        // the front edge
    readonly property color off: Qt.alpha(scheme.ink, 0.16)
    readonly property real lit: value > 0 ? Math.max(1, Math.round(value * columns)) : 0

    implicitWidth: Math.max(0, columns) * pitch
    implicitHeight: rows * pitch
    visible: columns > 0
    fragmentShader: Qt.resolvedUrl("bar.frag.qsb")
}
