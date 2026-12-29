import QtQuick
import qs

// A picture, at its own size or as large as fits.
Item {
    id: root
    property var sheet
    readonly property bool moving: sheet?.kind === "moving"
    readonly property var pic: moving ? turning.item : still
    // `file` knows the size without loading it. A photo may be lying on its side, and a drawing has none.
    readonly property var told: moving ? null : /.*?(\d{1,5}) ?x ?(\d{1,5})(?!.*\d ?x ?\d)/.exec(sheet?.detail ?? "")
    readonly property bool ready: pic?.status === Image.Ready && pic.implicitWidth > 0
    readonly property real ratio: ready ? pic.implicitWidth / pic.implicitHeight : 1
    readonly property size whole: !ready ? Qt.size(0, 0) : told ? (told[1] > told[2]) === (ratio > 1) ? Qt.size(Number(told[1]), Number(told[2])) : Qt.size(Number(told[2]), Number(told[1])) : Qt.size(pic.implicitWidth, pic.implicitHeight)
    readonly property real part: whole.width ? Math.min(1, sheet.most.width / whole.width, sheet.most.height / whole.height) : 1
    readonly property size wanted: Qt.size(Math.round(whole.width * part), Math.round(whole.height * part))
    readonly property int low: 60
    readonly property string said: whole.width && (told || moving) ? whole.width + " × " + whole.height : ""
    Image {
        id: still
        anchors.fill: parent
        visible: !root.moving
        asynchronous: true
        autoTransform: true
        fillMode: Image.PreserveAspectFit
        sourceSize: root.sheet ? Qt.size(root.sheet.most.width, root.sheet.most.height) : undefined
        source: root.sheet && !root.moving ? root.sheet.url : ""
        onStatusChanged: if (status === Image.Error && root.sheet) root.sheet.kind = "other"
    }
    Loader { id: turning; active: root.moving; anchors.fill: parent; sourceComponent: AnimatedImage { fillMode: Image.PreserveAspectFit; source: root.sheet?.url ?? "" } }
}
