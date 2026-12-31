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
    function take(clip: var): void { if (!clip) return; closed(); Clips.take(clip); Ui.show({ kind: "words", icon: Icons.clip, text: "Copied" }, 1200); }

    function write(text: string): void { closed(); Quickshell.execDetached(["wl-copy", "--", text]); Ui.show({ kind: "words", icon: Icons.drop, text: text + " copied" }, 1600); }

    Component.onCompleted: { Clips.refresh(); Qt.callLater(() => input.forceActiveFocus()); }
    onEnabledChanged: if (enabled) input.forceActiveFocus()

    width: 520
    height: 62 + Math.max(found.length ? 0 : 50, Math.min(388, view.contentHeight)) + 12
    implicitHeight: height
    Glide on height {}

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
        Keys.onPressed: event => { if (event.key === Qt.Key_Z && event.modifiers & Qt.ControlModifier && Undo.last) { Undo.take(); event.accepted = true; } else if (event.key === Qt.Key_P && event.modifiers & Qt.ControlModifier && root.found[view.currentIndex]) { Clips.pin(root.found[view.currentIndex]); event.accepted = true; } }
        Keys.onEscapePressed: text ? clear() : root.closed()
        Label { anchors.verticalCenter: parent.verticalCenter; visible: !input.text; text: "Clipboard"; size: 19; color: Qt.alpha(Theme.ink, 0.55) }
    }
    Pick {
        anchors { right: parent.right; rightMargin: 18 }
        y: 15
        visible: Undo.last !== null || Clips.list.length > 0
        bad: !Undo.last
        text: Undo.last ? "Undo" : "Clear"
        onClicked: if (Undo.last) Undo.take(); else Clips.wipe(null)
    }
    Label { x: 26; y: 74; visible: !root.found.length; text: input.text ? "No results" : "Empty"; color: Theme.soft }

    ListView {
        id: view
        Free { view: view }
        x: 12
        y: 62
        width: parent.width - 24
        height: parent.height - y - 12
        clip: true
        rebound: Settle {}
        model: ScriptModel { values: root.found; objectProp: "id" }
        keyNavigationWraps: true
        highlightMoveDuration: 0
        highlightResizeDuration: 0
        highlight: Rectangle { radius: Theme.row(17); color: Theme.raised }
        remove: Transition { NumberAnimation { property: "opacity"; to: 0; duration: Theme.t(120) } }
        displaced: Transition { NumberAnimation { property: "y"; duration: Theme.t(180); easing.type: Easing.OutCubic } }

        delegate: Item {
            id: clip
            required property var modelData
            required property int index
            readonly property bool current: ListView.isCurrentItem
            readonly property string file: (modelData.pin ? Clips.pinned : Clips.folder) + "/" + modelData.id
            width: view.width
            readonly property var tint: modelData.picture ? null : Clips.tint(modelData.text)
            height: modelData.picture ? 96 : tint ? 54 : Math.min(3, words.lineCount) * 19 + 24

            Process {
                running: clip.modelData.picture
                command: ["sh", "-c", 'mkdir -p "$(dirname "$2")"; [ -s "$2" ] || cliphist decode "$1" > "$2"', "show", clip.modelData.id, clip.file]
                onExited: shot.source = "file://" + clip.file
            }
            Rectangle { visible: clip.modelData.picture; x: 10; y: 8; width: 142; height: 80; radius: Theme.pic(12); color: Theme.card; border { width: Theme.hair; color: Theme.line } clip: true; Image { id: shot; anchors { fill: parent; margins: 4 } sourceSize: Qt.size(284, 160); fillMode: Image.PreserveAspectFit; asynchronous: true } }
            Rectangle { visible: clip.tint !== null; x: 12; anchors.verticalCenter: parent.verticalCenter; width: 34; height: 34; radius: Theme.row(11); color: clip.tint?.color ?? "transparent"; border { width: 1; color: Qt.alpha(Theme.ink, 0.25) } }
            Label { id: words; visible: !clip.modelData.picture; x: clip.tint ? 60 : 14; y: clip.tint ? 18 : 12; width: parent.width - (clip.tint ? 300 : 98); text: clip.modelData.text; wrapMode: Text.Wrap; maximumLineCount: 3; lineHeight: 19; lineHeightMode: Text.FixedHeight }
            Label { visible: clip.modelData.picture; x: 168; anchors.verticalCenter: parent.verticalCenter; text: clip.modelData.note; size: 12; color: Theme.soft }
            HoverHandler { id: over; cursorShape: Qt.PointingHandCursor; onPointChanged: if (hovered) view.currentIndex = clip.index }
            TapHandler { onTapped: root.take(clip.modelData) }
            Row {
                visible: clip.tint !== null && clip.current
                anchors { right: parent.right; rightMargin: 80; verticalCenter: parent.verticalCenter }
                spacing: 5
                Repeater { model: clip.tint?.forms ?? []; Pick { required property var modelData; text: modelData.name; ground: hovered ? Theme.mix(0.34) : Theme.mix(0.24); onClicked: root.write(modelData.text) } }
            }
            Button { anchors { right: parent.right; rightMargin: 42; verticalCenter: parent.verticalCenter } size: 28; icon.name: Icons.pin; on: clip.modelData.pin ?? false; opacity: clip.current || on ? 1 : 0; onClicked: Clips.pin(clip.modelData) }
            Button { anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } size: 28; icon.name: Icons.close; opacity: clip.current ? 1 : 0; onClicked: Clips.drop(clip.modelData) }
        }
    }
}
