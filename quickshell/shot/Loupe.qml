import QtQuick
import qs
import qs.parts

// What is under the pointer, much larger: one dot is one pixel. The color and the place are below.
Item {
    id: root
    property url picture
    property real px: 0
    property real py: 0
    property size whole: Qt.size(1920, 1080)
    readonly property string hex: read.hex
    readonly property int across: 17
    width: 170
    height: 212
    // The color of one pixel can only be read back from a canvas.
    Canvas {
        id: read
        property string hex: "#000000"
        width: 1; height: 1
        renderTarget: Canvas.Image
        readonly property string file: root.picture
        onFileChanged: if (file) loadImage(file)
        onImageLoaded: requestPaint()
        Connections { target: root; function onPxChanged(): void { read.requestPaint(); } function onPyChanged(): void { read.requestPaint(); } }
        onPaint: {
            if (!root.visible || !file || !isImageLoaded(file)) return;
            const c = getContext("2d");
            c.drawImage(file, root.px, root.py, 1, 1, 0, 0, 1, 1);
            const d = c.getImageData(0, 0, 1, 1).data;
            hex = "#" + [d[0], d[1], d[2]].map(v => v.toString(16).padStart(2, "0")).join("");
        }
    }
    Rectangle { width: 170; height: 170; radius: 85; color: Theme.ground; border { width: 1; color: Theme.raised } }
    Pixels { x: 7; y: 7; width: 156; height: 156; picture: root.picture; cells: root.across; from: Qt.point((root.px - 8) / root.whole.width, (root.py - 8) / root.whole.height); part: Qt.point(root.across / root.whole.width, root.across / root.whole.height) }
    Rectangle { x: 85 - 7; y: 85 - 7; width: 14; height: 14; radius: 7; color: "transparent"; border { width: 2; color: Theme.second } }
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 178; width: info.width + 24; height: 32; radius: 16
        color: Theme.ground
        border { width: 1; color: Theme.raised }
        Row { id: info; x: 12; height: 32; spacing: 8
            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 14; height: 14; radius: 7; color: root.hex; border { width: 1; color: Theme.soft } }
            Label { anchors.verticalCenter: parent.verticalCenter; text: root.hex; size: 13; strong: true }
            Label { anchors.verticalCenter: parent.verticalCenter; text: Math.round(root.px) + ", " + Math.round(root.py); size: 12; color: Theme.soft }
        }
    }
}
