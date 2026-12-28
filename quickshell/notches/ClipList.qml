pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.parts
import qs.services

// What you copied before. Enter or a click copies it again, Delete forgets it, and Ctrl + P keeps it at the top.
Item {
    id: root
    signal closed
    readonly property var found: {
        const words = input.text.trim().toLowerCase();
        return Clips.all.filter(c => !words || c.text.toLowerCase().includes(words));
    }
    property bool sure: false
    function take(clip: var): void { if (!clip) return; closed(); Clips.take(clip); Ui.show({ kind: "words", icon: Icons.clip, text: "Copied" }, 1200); }

    Component.onCompleted: { Clips.refresh(); Qt.callLater(() => input.forceActiveFocus()); }
    onEnabledChanged: if (enabled) input.forceActiveFocus()

    width: 520
    height: 62 + Math.max(found.length ? 0 : 50, Math.min(388, view.contentHeight)) + 12
    implicitHeight: height
    Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

    TextInput {
        id: input
        x: 26
        width: parent.width - 100
        height: 62
        verticalAlignment: Text.AlignVCenter
        clip: true
        color: Theme.ink
        selectionColor: Theme.ink
        selectedTextColor: Theme.ground
        font { family: Theme.font; pixelSize: 19 }
        onTextChanged: { view.currentIndex = 0; view.positionViewAtBeginning(); }
        Keys.onDownPressed: view.incrementCurrentIndex()
        Keys.onUpPressed: view.decrementCurrentIndex()
        Keys.onReturnPressed: root.take(root.found[view.currentIndex])
        Keys.onEnterPressed: root.take(root.found[view.currentIndex])
        Keys.onDeletePressed: event => { if (cursorPosition < text.length) event.accepted = false; else if (root.found[view.currentIndex]) Clips.drop(root.found[view.currentIndex]); }
        Keys.onPressed: event => { if (event.key === Qt.Key_P && event.modifiers & Qt.ControlModifier && root.found[view.currentIndex]) { Clips.pin(root.found[view.currentIndex]); event.accepted = true; } }
        Keys.onEscapePressed: text ? clear() : root.closed()
        Label { anchors.verticalCenter: parent.verticalCenter; visible: !input.text; text: "Clipboard"; size: 19; color: Qt.alpha(Theme.ink, 0.55) }
    }
    Pick {
        anchors { right: parent.right; rightMargin: 18 }
        y: 15
        visible: Clips.list.length > 0
        bad: true
        text: root.sure ? "Clear all?" : "Clear"
        onTapped: { if (root.sure) Clips.wipe(); root.sure = !root.sure; unsure.restart(); }
        Timer { id: unsure; interval: 2500; onTriggered: root.sure = false }
    }
    Label { x: 26; y: 74; visible: !root.found.length; text: input.text ? "No results" : "Empty"; color: Theme.soft }

    ListView {
        id: view
        x: 12
        y: 62
        width: parent.width - 24
        height: parent.height - y - 12
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: ScriptModel { values: root.found; objectProp: "id" }
        keyNavigationWraps: true
        highlightMoveDuration: 130
        highlightResizeDuration: 130
        highlight: Rectangle { radius: Theme.r(17); color: Theme.raised }
        remove: Transition { NumberAnimation { property: "opacity"; to: 0; duration: 120 } }
        displaced: Transition { NumberAnimation { property: "y"; duration: 180; easing.type: Easing.OutCubic } }

        delegate: Item {
            id: clip
            required property var modelData
            required property int index
            readonly property bool current: ListView.isCurrentItem
            readonly property string file: (modelData.pin ? Clips.pinned : Clips.folder) + "/" + modelData.id
            width: view.width
            height: modelData.picture ? 96 : Math.min(3, words.lineCount) * 19 + 24

            Process {
                running: clip.modelData.picture
                command: ["sh", "-c", 'mkdir -p "$(dirname "$2")"; [ -s "$2" ] || cliphist decode "$1" > "$2"', "show", clip.modelData.id, clip.file]
                onExited: shot.source = "file://" + clip.file
            }
            Rectangle { visible: clip.modelData.picture; x: 10; y: 8; width: 142; height: 80; radius: Theme.r(12); color: Theme.card; border { width: Theme.hair; color: Theme.line } clip: true; Image { id: shot; anchors { fill: parent; margins: 4 } sourceSize: Qt.size(284, 160); fillMode: Image.PreserveAspectFit; asynchronous: true } }
            Label { id: words; visible: !clip.modelData.picture; x: 14; y: 12; width: parent.width - 98; text: clip.modelData.text; wrapMode: Text.Wrap; maximumLineCount: 3; lineHeight: 19; lineHeightMode: Text.FixedHeight }
            Label { visible: clip.modelData.picture; x: 168; anchors.verticalCenter: parent.verticalCenter; text: clip.modelData.note; size: 12; color: Theme.soft }
            HoverHandler { id: over; cursorShape: Qt.PointingHandCursor; onPointChanged: if (hovered) view.currentIndex = clip.index }
            TapHandler { onTapped: root.take(clip.modelData) }
            Button { anchors { right: parent.right; rightMargin: 42; verticalCenter: parent.verticalCenter } size: 28; icon: Icons.pin; on: clip.modelData.pin ?? false; opacity: clip.current || on ? 1 : 0; onTapped: Clips.pin(clip.modelData) }
            Button { anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } size: 28; icon: Icons.close; opacity: clip.current ? 1 : 0; onTapped: Clips.drop(clip.modelData) }
        }
    }
}
