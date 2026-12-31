import QtQuick
import QtQuick.Templates as T
import qs

// Qt's Slider from 0 to 1, as a row of dots. Drag or click it, use the arrow keys, and in a panel scroll on it. The icon can be
// tapped. `moved` comes when you move it, and `value` is where to.
T.Slider {
    id: root
    property string icon: ""
    property bool dim: false
    property bool bare: false                       // only the dots and the number, for rows of settings
    property string said: Math.round(value * 100)   // what stands at the end
    property color ground: Theme.raised
    signal iconTapped
    // While you drag it is there at once. Set by something else, the dots run to it.
    property real shown: value
    Behavior on shown { enabled: !root.pressed; NumberAnimation { duration: Theme.t(260); easing.type: Easing.OutCubic } }

    readonly property int start: icon ? 42 : bare ? 0 : 14
    readonly property int room: width - start - (bare ? 58 : Math.max(52, end.implicitWidth + 28))
    leftPadding: start                              // Qt measures between these
    rightPadding: width - start - room
    stepSize: 0.04                                  // of the arrow keys
    focusPolicy: Qt.TabFocus
    implicitWidth: 200
    implicitHeight: 40
    handle: Item {}

    background: Rectangle {
        radius: Theme.knob(height)
        color: root.bare ? "transparent" : root.ground
        Icon { visible: root.icon !== ""; path: root.icon; x: 13; anchors.verticalCenter: parent.verticalCenter; color: root.dim ? Theme.soft : Theme.ink }
        DotBar {
            x: root.start
            anchors.verticalCenter: parent.verticalCenter
            columns: Math.floor(root.room / pitch)
            rows: root.bare ? 2 : 3
            pitch: 7
            dot: 4
            value: root.shown
            color: root.dim ? Theme.soft : Theme.ink
            last: root.dim ? Theme.soft : Theme.second
        }
        Label { id: end; anchors { right: parent.right; rightMargin: root.bare ? 0 : 14; verticalCenter: parent.verticalCenter } text: root.said; size: 13; strong: !root.bare; color: root.bare ? Theme.soft : Theme.ink }
        Mark { on: root.visualFocus }
    }
    // Before the track, so a press here doesn't move it to the beginning.
    T.AbstractButton { width: root.start; height: parent.height; visible: root.icon !== ""; focusPolicy: Qt.NoFocus; onClicked: root.iconTapped() }
    // Not in a window with a page to scroll: it would change under your fingers. Qt's own wheelEnabled counts a touchpad three times as fast.
    Steps { enabled: !Theme.windowed(root); onStepped: by => { for (let i = Math.abs(by); i; i--) if (by > 0) root.increase(); else root.decrease(); root.moved(); } }
    HoverHandler { cursorShape: Theme.hand(root) }
}
