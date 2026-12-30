import QtQuick
import qs
import qs.services

// What a QML file of yours makes. It is made again whenever the file changes, and a mistake is shown in its place.
Item {
    id: root
    property string path
    property url beside              // the folder it could be from: whatever is there can be used in it
    property Item tile: null         // for a widget
    property bool plain: false       // nothing is said about a mistake
    property Item made: null
    property string wrong: ""
    readonly property var text: Own.texts[path]
    readonly property bool held: Own.held.includes(path)
    onTextChanged: Qt.callLater(root.make)
    onPathChanged: Qt.callLater(root.make)
    onHeldChanged: Qt.callLater(root.make)
    function make(): void {
        if (!root) return;
        wrong = "";
        if (held) { made?.destroy(); made = null; wrong = "Paused: the shell crashed with it"; return; }
        if (text === undefined) return;
        Own.tries(path);
        let next = null;
        // A widget gets its tile from here, because something made from a text can't be given anything.
        try { next = Qt.createQmlObject(text.replace(/required property Item tile\b/, "property Item tile: parent?.tile ?? null"), root, beside); }
        catch (e) { const first = e.qmlErrors?.[0]; wrong = first ? "Line " + first.lineNumber + ": " + first.message : String(e); }
        if (!next) return;           // the one from before stays
        made?.destroy();
        made = next;
        if (next.anchors) next.anchors.fill = root;
    }
    Rectangle {
        visible: root.wrong !== "" && !root.plain
        z: 1
        anchors { fill: parent; margins: 10 }
        radius: Theme.r(26)
        color: Theme.ground
        border { width: 1; color: Theme.alert }
        clip: true
        Column {
            anchors { left: parent.left; right: parent.right; margins: 16; verticalCenter: parent.verticalCenter }
            spacing: 4
            Label { width: parent.width; text: root.path.split("/").pop(); strong: true }
            Label { width: parent.width; text: root.wrong; size: 12; color: Theme.soft; wrapMode: Text.Wrap; maximumLineCount: 4 }
            Label { visible: root.held; text: "Click to try again"; size: 12; color: Theme.accent }
        }
        Press { onClicked: if (root.held) Own.free(root.path); else Own.edit(root.path) }
    }
}
