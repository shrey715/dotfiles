import QtQuick
import qs
import qs.services

// A picture drawn as dots, moving ones as well. `round` makes it a disc, and `spinning` turns the picture under the dots.
ShaderEffect {
    id: root
    property var scheme: Theme         // or a desktop tile, which has colors of its own
    property url picture
    property real cells: 26
    property bool round: true
    property real sharp: 0
    property bool spinning: false
    readonly property bool moving: /\.(gif|webp)$/i.test(String(picture))
    readonly property real wide: width
    readonly property real circle: round ? 1 : 0
    property real spin: 0
    property color face: scheme.ink
    // On a light ground the dark parts are the ink.
    property color color: scheme.light ? Qt.alpha(face, 0.1) : face
    property color off: scheme.light ? face : Qt.alpha(face, 0.1)
    // The dots are few, so a dozen steps a second look the same as sixty and cost a fifth.
    Timer { interval: 80; repeat: true; running: root.spinning && root.visible && !Saver.on; onTriggered: root.spin = (root.spin + 0.0057) % 1 }
    property var source: seen
    ShaderEffectSource {
        id: seen
        visible: false
        width: 160
        height: 160
        sourceItem: root.moving ? film.item : still
        textureSize: Qt.size(160, 160)
        mipmap: true
        hideSource: true
    }
    Image { id: still; width: 160; height: 160; opacity: 0.999; visible: !root.moving && status === Image.Ready; fillMode: Image.PreserveAspectCrop; asynchronous: true; source: root.moving ? "" : root.picture; sourceSize: Qt.size(160, 160) }
    Loader { id: film; active: root.moving; sourceComponent: AnimatedImage { width: 160; height: 160; fillMode: Image.PreserveAspectCrop; source: root.picture; playing: root.visible; cache: false } }
    fragmentShader: Qt.resolvedUrl("halftone.frag.qsb")
}
