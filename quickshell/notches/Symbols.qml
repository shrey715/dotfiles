pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.parts
import qs.services

// Emoji, faces made of letters, and signs. Enter or a click types it where you were, and copies it. Tab changes the kind.
Item {
    id: root
    property string kind: "emoji"           // emoji, faces, signs
    signal closed
    readonly property var kinds: ["emoji", "faces", "signs"]
    readonly property var all: Signs[kind]
    readonly property string typed: input.text.trim().toLowerCase()
    // A name that starts with what you typed comes first.
    readonly property var found: {
        if (!typed) return all;
        const words = typed.split(/\s+/), hits = all.filter(e => { const text = e.n + " " + e.w; return words.every(w => text.includes(w)); });
        const rank = e => e.n === typed ? 0 : e.n.startsWith(typed) ? 1 : (" " + e.n).includes(" " + typed) ? 2 : (" " + e.w).includes(" " + typed) ? 3 : 4;
        return hits.map(e => [rank(e), e]).sort((a, b) => a[0] - b[0]).map(e => e[1]);
    }
    readonly property int across: kind === "faces" ? 3 : 11
    readonly property bool past: kind === "emoji" && !typed && Signs.recent.length > 0
    readonly property var now: found[grid.currentIndex] ?? null
    function put(what: string): void { if (!what) return; closed(); Signs.put(what); }
    function turn(by: int): void { kind = kinds[(kinds.indexOf(kind) + by + 3) % 3]; }
    onFoundChanged: grid.currentIndex = 0

    Component.onCompleted: { Signs.watchers++; Qt.callLater(() => input.forceActiveFocus()); }
    Component.onDestruction: Signs.watchers--
    onEnabledChanged: if (enabled) input.forceActiveFocus()

    width: 540
    height: 440
    implicitHeight: height

    Icon { x: 24; y: 21; path: Icons.search; size: 19; color: Theme.soft }
    TextInput {
        id: input
        x: 58
        width: parent.width - 80
        height: 62
        verticalAlignment: Text.AlignVCenter
        clip: true
        color: Theme.ink
        selectionColor: Theme.ink
        selectedTextColor: Theme.ground
        font { family: Theme.font; pixelSize: 18 }
        Keys.onRightPressed: grid.moveCurrentIndexRight()
        Keys.onLeftPressed: grid.moveCurrentIndexLeft()
        Keys.onDownPressed: grid.moveCurrentIndexDown()
        Keys.onUpPressed: grid.moveCurrentIndexUp()
        Keys.onTabPressed: root.turn(1)
        Keys.onBacktabPressed: root.turn(-1)
        Keys.onReturnPressed: root.put(Signs.toned(root.now))
        Keys.onEnterPressed: root.put(Signs.toned(root.now))
        Keys.onEscapePressed: text ? clear() : root.closed()
        Label { anchors.verticalCenter: parent.verticalCenter; visible: !input.text; text: "Search"; size: 18; color: Qt.alpha(Theme.ink, 0.55) }
    }
    Row {
        x: 18; y: 62; spacing: 6
        Repeater { model: [["emoji", "Emoji"], ["faces", "Kaomoji"], ["signs", "Symbols"]]; Pick { required property var modelData; text: modelData[1]; on: root.kind === modelData[0]; onTapped: { root.kind = modelData[0]; input.forceActiveFocus(); } } }
    }

    component Cell: Rectangle {
        id: cell
        property string what
        property bool on: false
        radius: Theme.r(13)
        color: on ? Theme.accent : over.hovered ? Theme.raised : "transparent"
        Text {
            anchors.centerIn: parent
            text: cell.what
            textFormat: Text.PlainText
            color: cell.on ? Theme.ground : Theme.ink
            font { family: root.kind === "emoji" ? "Noto Color Emoji" : Theme.font; pixelSize: root.kind === "emoji" ? 25 : root.kind === "faces" ? 14 : 20 }
        }
        HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
        TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.put(cell.what) }
    }
    Item {
        id: last
        visible: root.past
        x: 18; y: 106; width: parent.width - 36
        height: visible ? 78 : 0
        Label { x: 6; text: "Recent"; size: 12; color: Theme.soft }
        Row { y: 22; Repeater { model: Signs.recent.slice(0, 11); Cell { required property string modelData; what: modelData; width: 45.8; height: 46 } } }
    }
    GridView {
        id: grid
        x: 18
        y: 108 + last.height
        width: parent.width - 34
        height: parent.height - y - 54
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        cellWidth: Math.floor(width / root.across * 10) / 10 - 0.05
        cellHeight: 46
        model: root.found
        delegate: Item {
            id: one
            required property var modelData
            required property int index
            width: grid.cellWidth
            height: 46
            Cell { anchors.fill: parent; what: Signs.toned(one.modelData); on: one.index === grid.currentIndex }
            HoverHandler { onHoveredChanged: if (hovered) named.over = one.modelData; else if (named.over === one.modelData) named.over = null }
        }
    }
    Rectangle { x: 18; anchors { bottom: parent.bottom; bottomMargin: 48 } width: parent.width - 36; height: 1; color: Theme.card; border { width: Theme.hair; color: Theme.line } }
    Label {
        id: named
        property var over: null
        x: 26
        anchors { bottom: parent.bottom; bottomMargin: 15 }
        width: parent.width - x - (tones.visible ? tones.width + 40 : 26)
        text: { const name = (over ?? root.now)?.n ?? (Signs.emoji.length ? "No results" : ""); return name.charAt(0).toUpperCase() + name.slice(1); }
        size: 13
        color: Theme.soft
    }
    Row {
        id: tones
        visible: root.kind === "emoji"
        anchors { right: parent.right; rightMargin: 24; bottom: parent.bottom; bottomMargin: 13 }
        spacing: 4
        Repeater {
            model: ["#ffcc4d", "#f7dece", "#f3d2a2", "#d5ab88", "#af7e57", "#7c533e"]
            Rectangle {
                id: tone
                required property color modelData
                required property int index
                width: 24; height: 24; radius: 12
                color: "transparent"
                border { width: 2; color: Signs.tone === index ? Theme.ink : "transparent" }
                Rectangle { anchors.centerIn: parent; width: 14; height: 14; radius: 7; color: tone.modelData }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: Signs.pick(tone.index) }
            }
        }
    }
}
