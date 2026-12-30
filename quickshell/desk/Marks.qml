import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.parts
import qs.services

// What a preset draws on the wallpaper: measuring marks, a grid of points, or the picture itself printed in dots. It is
// drawn once, and again only when something about it changes.
PanelWindow {
    id: root
    readonly property string kind: Prefs.now.marks
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {}
    // Above the wallpaper program, which comes to the front of its layer with every new picture
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "marks"
    Component.onCompleted: Ui.under()

    Loader {
        anchors.fill: parent
        active: root.kind === "print"
        sourceComponent: Image {
            id: picture
            // The old print fades from the paper before the new one is made.
            readonly property string next: Paper.fitted ? "file://" + Paper.fitted : ""
            property real press: 0
            onNextChanged: change.restart()
            Component.onCompleted: source = next
            onStatusChanged: if (status === Image.Ready) grow.restart()
            SequentialAnimation { id: change; ScriptAction { script: grow.stop() } NumberAnimation { target: picture; property: "press"; to: 0; duration: Theme.t(260); easing.type: Easing.InQuad } ScriptAction { script: picture.source = picture.next } }
            NumberAnimation { id: grow; target: picture; property: "press"; to: 1; duration: Theme.t(700); easing.type: Easing.OutCubic }
            sourceSize: Qt.size(root.width / 3, 0)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            layer.enabled: true
            layer.effect: ShaderEffect {
                readonly property real wide: picture.width
                readonly property real high: picture.height
                readonly property real cell: 9
                readonly property color paper: Theme.ground
                readonly property color color: Theme.mix(0.8)
                readonly property real dark: Theme.light ? 1 : 0
                readonly property real press: picture.press
                fragmentShader: Qt.resolvedUrl("../parts/print.frag.qsb")
            }
        }
    }
    Loader { anchors.fill: parent; active: root.kind.startsWith("my/"); sourceComponent: Written { path: Own.path("overlays", root.kind.slice(3)); beside: Qt.resolvedUrl("Written.qml"); plain: true } }
    Canvas {
        id: sheet
        anchors.fill: parent
        visible: ["survey", "grid"].includes(root.kind)
        readonly property var look: [root.kind, String(Theme.line), String(Theme.ink), width, height]
        onLookChanged: requestPaint()
        onPaint: {
            const c = getContext("2d"), w = width, h = height;
            c.reset();
            if (root.kind === "grid") {
                for (let x = 24, i = 0; x < w; x += 48, i++) for (let y = 24, j = 0; y < h; y += 48, j++) {
                    const cross = i % 4 === 0 && j % 4 === 0;
                    c.fillStyle = c.strokeStyle = Qt.alpha(Theme.line, cross ? 0.7 : 0.35);
                    if (!cross) { c.beginPath(); c.arc(x, y, 1.1, 0, 7); c.fill(); continue; }
                    c.lineWidth = 1;
                    c.beginPath(); c.moveTo(x - 5, y); c.lineTo(x + 5, y); c.moveTo(x, y - 5); c.lineTo(x, y + 5); c.stroke();
                }
                return;
            }
            c.lineWidth = 1;
            c.strokeStyle = Qt.alpha(Theme.line, 0.8);
            const line = (a, b, x, y) => { c.beginPath(); c.moveTo(a, b); c.lineTo(x, y); c.stroke(); };
            const cross = (x, y, r) => { line(x - r, y, x + r, y); line(x, y - r, x, y + r); };
            // A scale: the middle has the longest tick, and one end a ring
            const scale = (x, y, long, ring) => {
                line(x, y, x + long, y);
                for (let i = 1; i < 16; i++) { const t = i === 8 ? 9 : i % 4 === 0 ? 6 : i % 3 === 0 ? 4 : 0; if (t) line(x + long * i / 16, y - t, x + long * i / 16, y + t); }
                if (ring) { c.beginPath(); c.arc(x, y, 6, 0, 7); c.stroke(); cross(x, y, 10); }
            };
            scale(w * 0.055, h * 0.62, 420, true);
            scale(w * 0.70, h * 0.80, 300, false);
            line(w * 0.965, 0, w * 0.965, h * 0.46);
            line(w * 0.86, h * 0.075, w, h * 0.075);
            cross(w * 0.965, h * 0.075, 9);
            c.strokeRect(w * 0.055, h * 0.70, 230, 190);
            c.strokeRect(w * 0.055 + 230 - 12, h * 0.70 + 190 - 12, 24, 24);
            for (const [x, y] of [[0.055, 0.12], [0.30, 0.86], [0.46, 0.20], [0.70, 0.72], [0.93, 0.90], [0.40, 0.55]]) cross(w * x, h * y, 5);
        }
    }
}
