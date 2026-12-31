pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services as Services

// On the desktop, when no window covers it: your notes, and a menu with a right click.
Item {
    id: root
    required property string monitor
    required property bool seen
    // A note of a screen that isn't there is shown on the first one.
    readonly property var mine: Services.Notes.list.filter(n => n.screen === monitor || Quickshell.screens[0]?.name === monitor && !Quickshell.screens.some(s => s.name === n.screen))
    default property alias tiles: below.data     // under the notes, but over the part that listens for clicks
    onSeenChanged: if (!seen) { menu.open = false; Services.Notes.write(); }

    MouseArea {
        id: bare
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPressed: mouse => {
            forceActiveFocus();
            if (mouse.button === Qt.LeftButton) { menu.open = false; return; }
            // One that is still open somewhere else is gone at once, and grows here.
            menu.still = true;
            menu.open = false;
            menu.x = Math.min(mouse.x, width - menu.width - 12);
            menu.y = Math.min(mouse.y, height - menu.height - 12);
            menu.from = Qt.point(mouse.x - menu.x, mouse.y - menu.y);
            menu.still = false;
            menu.open = true;
        }
    }
    // While the menu is open, a click anywhere closes it.
    Item { id: below; anchors.fill: parent; enabled: !menu.open }
    Repeater {
        model: ScriptModel { values: root.mine; objectProp: "id" }
        Rectangle {
            id: note
            required property var modelData
            property int tint: modelData.tint
            readonly property color ground: [Theme.card, Theme.ink, Theme.second][tint] ?? Theme.card
            readonly property color ink: tint === 0 ? Theme.ink : Theme.ground
            x: Math.max(0, Math.min(root.width - width, modelData.x))
            y: Math.max(Theme.bar, Math.min(root.height - height, modelData.y))
            width: Math.max(160, modelData.w)
            height: Math.max(90, modelData.h)
            radius: Theme.r(22)
            color: ground
            Behavior on color { ColorAnimation { duration: Theme.t(160) } }
            HoverHandler { id: over }
            function keep(): void { Services.Notes.change(modelData.id, { x: Math.round(x), y: Math.round(y), w: Math.round(width), h: Math.round(height), tint, screen: root.monitor }); }
            MouseArea { height: 34; width: parent.width; cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor; drag { target: note; minimumX: 0; maximumX: root.width - note.width; minimumY: Theme.bar; maximumY: root.height - note.height } onReleased: note.keep() }
            Row {
                anchors { right: parent.right; rightMargin: 8 }
                y: 6
                spacing: 2
                opacity: over.hovered || text.activeFocus ? 1 : 0
                Fade on opacity {}
                Repeater {
                    model: [{ icon: Icons.drop, run: () => { note.tint = (note.tint + 1) % 3; note.keep(); } }, { icon: Icons.close, run: () => Services.Notes.drop(note.modelData.id) }]
                    Item { id: key; required property var modelData; width: 26; height: 26; Icon { anchors.centerIn: parent; path: key.modelData.icon; size: 14; color: note.ink } HoverHandler { cursorShape: Qt.PointingHandCursor } TapHandler { onTapped: key.modelData.run() } }
                }
            }
            Flickable {
                id: view
                Free { view: view }
                anchors { fill: parent; leftMargin: 18; rightMargin: 14; topMargin: 32; bottomMargin: 14 }
                contentHeight: text.height
                clip: true
                rebound: Settle {}
                TextEdit {
                    id: text
                    width: view.width
                    height: Math.max(implicitHeight, view.height)
                    text: note.modelData.text
                    wrapMode: TextEdit.Wrap
                    textFormat: TextEdit.PlainText
                    selectByMouse: true
                    color: note.ink
                    selectionColor: note.ink
                    selectedTextColor: note.ground
                    font { family: Theme.font; pixelSize: 15 }
                    onTextChanged: if (activeFocus) Services.Notes.change(note.modelData.id, { text: text.text })
                    onCursorRectangleChanged: { if (cursorRectangle.y < view.contentY) view.contentY = cursorRectangle.y; else if (cursorRectangle.y + cursorRectangle.height > view.contentY + view.height) view.contentY = cursorRectangle.y + cursorRectangle.height - view.height; }
                    Keys.onEscapePressed: bare.forceActiveFocus()
                    Component.onCompleted: if (Services.Notes.fresh === note.modelData.id) { Services.Notes.fresh = ""; forceActiveFocus(); }
                }
            }
            MouseArea {
                anchors { right: parent.right; bottom: parent.bottom }
                width: 22
                height: 22
                cursorShape: Qt.SizeFDiagCursor
                property point from
                onPressed: mouse => from = Qt.point(mouse.x, mouse.y)
                onPositionChanged: mouse => { note.width = Math.max(160, Math.min(root.width - note.x, note.width + mouse.x - from.x)); note.height = Math.max(90, Math.min(root.height - note.y, note.height + mouse.y - from.y)); }
                onReleased: note.keep()
            }
        }
    }
    Rectangle {
        id: menu
        property bool open: false
        property bool still: false
        property point from                // where you clicked, and it grows from there
        property real size: open ? 1 : 0.88
        visible: opacity > 0
        enabled: open
        opacity: open ? 1 : 0
        transform: Scale { origin.x: menu.from.x; origin.y: menu.from.y; xScale: menu.size; yScale: menu.size }
        Fade on opacity { enabled: !menu.still }
        Glide on size { enabled: !menu.still; shrink: 0.14 }
        width: list.width + 16
        height: list.height + 16
        radius: Theme.r(22)
        color: Theme.ground
        border { width: 1; color: Theme.raised }
        Menu {
            id: list
            x: 8
            y: 8
            onRan: menu.open = false
            rows: [
                { icon: Icons.page, text: "New note", run: () => Services.Notes.add("", menu.x, menu.y, root.monitor) },
                Services.Notes.gone !== null && { icon: Icons.again, text: "Restore note", run: () => Services.Notes.back() },
                "line",
                { icon: Icons.prompt, text: "Terminal", key: "Super Q", run: () => Services.Launch.app(["kitty"], "kitty", "") },
                { icon: Icons.folder, text: "Files", key: "Super E", run: () => Services.Files.show("", []) },
                "line",
                { icon: Icons.sliders, text: "Arrange desktop", run: () => Ui.arrange("desktop", root.monitor) },
                { icon: Icons.picture, text: "Wallpaper", run: () => Services.Prefs.visit("Personalization") },
                { icon: Icons.screen, text: "Displays", run: () => Services.Prefs.visit("Displays") },
                { icon: Icons.cog, text: "Settings", key: "Super I", run: () => Services.Prefs.visit("") }
            ]
        }
    }
}
