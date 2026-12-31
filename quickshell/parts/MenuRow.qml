import QtQuick
import QtQuick.Templates as T
import qs

// A row of a menu: Qt's MenuItem, drawn our way. `row` is { icon, text, key, on, bad, run }, or "line" for one between them.
T.MenuItem {
    id: root
    property var row: null
    readonly property bool line: row === "line"
    readonly property bool bad: row?.bad ?? false
    readonly property bool over: enabled && (hovered || highlighted || visualFocus || touch.slid)
    readonly property color face: over && bad ? Theme.over(Theme.alert) : Theme.ink
    text: line ? "" : row?.text ?? ""
    enabled: !line
    implicitWidth: 272
    implicitHeight: line ? 13 : 38
    hoverEnabled: true
    focusPolicy: Qt.TabFocus
    Keys.onReturnPressed: click()
    Keys.onEnterPressed: click()
    background: Item {
        Rectangle { visible: root.line; anchors.centerIn: parent; width: parent.width - 24; height: 1; color: Theme.raised }
        Rectangle {
            visible: !root.line
            anchors.fill: parent
            radius: Theme.row(13)
            color: root.over ? root.bad ? Theme.alert : Theme.raised : "transparent"
            Hover on color {}
        }
    }
    contentItem: Item {
        visible: !root.line
        scale: root.pressed || touch.slid ? 0.97 : 1
        Glide on scale { time: 0.14 }
        Icon { x: 12; anchors.verticalCenter: parent.verticalCenter; path: root.row?.icon ?? ""; size: 17; color: root.face }
        Label { x: 42; width: parent.width - 42 - (root.row?.key ? 74 : root.row?.on ? 32 : 10); anchors.verticalCenter: parent.verticalCenter; text: root.text; color: root.face }
        Label { anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } visible: !dot.visible; text: root.row?.key ?? ""; size: 11; color: root.over && root.bad ? root.face : Theme.soft }
        Rectangle { id: dot; visible: root.row?.on ?? false; anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } width: 8; height: 8; radius: 4; color: Theme.second }
    }
    MenuTouch { id: touch; enabled: !root.line; onChosen: root.click() }
    HoverHandler { cursorShape: Theme.hand(root) }
}
