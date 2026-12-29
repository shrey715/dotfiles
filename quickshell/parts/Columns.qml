import QtQuick
import qs

// Columns of dots, each as tall as its value from 0 to 1, with the top one red. Up to 60 columns of 15, drawn as
// one piece by music.frag.
ShaderEffect {
    id: root
    property var scheme: Theme         // or a desktop tile, which has colors of its own
    property var values: []
    property real columns: 24
    property real rows: 6
    property real pitch: 7
    property real dot: 5
    property real unlit: 0.12
    property color color: scheme.ink
    property color last: scheme.second
    readonly property real wide: dot
    readonly property color off: Qt.alpha(scheme.ink, unlit)
    readonly property var tall: {
        const all = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
        for (let i = 0; i < Math.min(columns, values.length); i++) all[Math.floor(i / 5)] += Math.max(0, Math.min(rows, Math.round(values[i] * rows))) * (1 << i % 5 * 4);
        return all;
    }
    readonly property vector4d one: Qt.vector4d(tall[0], tall[1], tall[2], tall[3])
    readonly property vector4d two: Qt.vector4d(tall[4], tall[5], tall[6], tall[7])
    readonly property vector4d three: Qt.vector4d(tall[8], tall[9], tall[10], tall[11])
    implicitWidth: columns * pitch
    implicitHeight: rows * pitch
    fragmentShader: Qt.resolvedUrl("music.frag.qsb")
}
