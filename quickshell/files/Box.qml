import QtQuick
import qs
import qs.parts

// The box at the top of every window with files. Words narrow the folder down and then search below it, and what starts with / or ~
// is a path that Tab completes.
Rectangle {
    id: root
    property var folder: null
    property var pane: null
    property alias input: input
    property bool saving: false
    signal chosen                               // Enter, on what is chosen in the list
    signal tabbed
    height: 48
    radius: Theme.knob(height)
    color: Theme.card
    border { width: 1.5; color: input.activeFocus ? Theme.ink : Theme.raised; Behavior on color { ColorAnimation { duration: Theme.fast } } }
    HoverHandler { cursorShape: Qt.IBeamCursor }
    TapHandler { onTapped: input.forceActiveFocus() }
    // Another side or tab brings its own words.
    onFolderChanged: input.text = folder?.typed ?? ""
    Connections { target: root.folder; function onTypedChanged(): void { if (input.text !== root.folder.typed) input.text = root.folder.typed; } }
    Icon { x: 16; anchors.verticalCenter: parent.verticalCenter; path: root.folder?.isPath ? Icons.folder : Icons.search; size: 18; color: Theme.soft }
    TextInput {
        id: input
        x: 46
        width: parent.width - 62
        height: parent.height
        verticalAlignment: Text.AlignVCenter
        clip: true
        color: Theme.ink
        selectionColor: Theme.ink
        selectedTextColor: Theme.ground
        selectByMouse: true
        font { family: root.folder?.isPath ? Theme.mono : Theme.font; pixelSize: 16 }
        onTextChanged: if (root.folder) root.folder.typed = text
        Keys.onPressed: event => {
            const f = root.folder, enter = event.key === Qt.Key_Return || event.key === Qt.Key_Enter;
            event.accepted = true;
            if (event.key === Qt.Key_Tab) { if (f.isPath) text = f.finish(); else root.tabbed(); }
            else if (enter && f.isPath && text.endsWith("/")) f.go(f.shown);
            else if (enter) root.chosen();
            else if (event.key === Qt.Key_Backspace && !text) f.up();
            else if (!root.pane.key(event, true)) event.accepted = false;
        }
        Label { anchors.verticalCenter: parent.verticalCenter; visible: !input.text; text: "Search, or type a path"; size: 16; color: Qt.alpha(Theme.ink, 0.5) }
    }
}
