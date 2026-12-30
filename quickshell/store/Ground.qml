import QtQuick
import Quickshell.Widgets
import qs

// The color of an app, with dots that get larger towards the far corner. What stands on it is cut off at its edges.
ClippingRectangle {
    id: root
    property string tone: ""
    readonly property color face: tone ? Qt.color(tone) : Theme.card
    readonly property color ink: tone && Theme.weight(face) > 0.55 ? "#101010" : tone ? "#ffffff" : Theme.ink
    default property alias inner: inside.data
    radius: Theme.r(24)
    color: face
    readonly property int step: 14
    // Made once for each size, as a picture: it costs nothing after that.
    Image {
        readonly property int wide: Math.ceil(root.width / root.step)
        readonly property int tall: Math.ceil(root.height / root.step)
        width: wide * root.step
        height: tall * root.step
        sourceSize: Qt.size(width, height)
        asynchronous: true
        cache: false
        opacity: 0.13
        source: {
            if (width < 10 || height < 10) return "";
            let dots = "";
            for (let j = 0; j < tall; j++) for (let i = Math.floor(wide * 0.35); i < wide; i++) { const r = Math.max(0, (i / wide - 0.45) * 0.9 + (j / tall - 0.35) * 0.55) * 7.2; if (r > 0.5) dots += "<circle cx='" + (i * 14 + 7) + "' cy='" + (j * 14 + 7) + "' r='" + Math.min(6.2, r).toFixed(1) + "'/>"; }
            return "data:image/svg+xml;utf8," + encodeURIComponent("<svg xmlns='http://www.w3.org/2000/svg' width='" + wide * 14 + "' height='" + tall * 14 + "' fill='" + (Theme.weight(root.face) > 0.55 ? "#000" : "#fff") + "'>" + dots + "</svg>");
        }
    }
    Item { id: inside; anchors.fill: parent }
}
