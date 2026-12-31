import QtQuick
import QtQuick.Templates as T
import qs

// All of what it is in can be clicked, or pressed with the keyboard. It draws nothing but the mark of that. `text` is what a
// screen reader says.
T.AbstractButton {
    id: root
    property real round: parent?.radius ?? 0
    anchors.fill: parent
    hoverEnabled: true
    focusPolicy: Qt.TabFocus
    // The arrows go along a list. One that is a single stop for Tab, such as a sidebar, says itself where they go: `walk`.
    property var walk: null
    function step(by: int): void { if (walk) walk(by); else nextItemInFocusChain(by > 0)?.forceActiveFocus(by > 0 ? Qt.TabFocusReason : Qt.BacktabFocusReason); }
    Keys.onUpPressed: step(-1)
    Keys.onDownPressed: step(1)
    Keys.onReturnPressed: click()
    Keys.onEnterPressed: click()
    background: Rectangle { color: "transparent"; radius: root.round; Mark { on: root.visualFocus } }
    HoverHandler { cursorShape: Theme.hand(root) }
}
