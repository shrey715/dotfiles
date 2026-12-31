pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T
import qs
import qs.parts
import qs.services

// A few values of one setting to choose from: [{ text, value }], each a RadioButton of Qt. What marks the chosen one glides to
// the next. The arrow keys go along it, and Tab leaves it.
Rectangle {
    id: root
    property string setting
    property var values: []
    readonly property int at: values.findIndex(v => Prefs.now[setting] === v.value)
    function step(by: int): void { const to = at + by; if (!values[to]) return; Prefs.set(setting, values[to].value); all.itemAt(to).forceActiveFocus(Qt.TabFocusReason); }
    Keys.onLeftPressed: step(-1)
    Keys.onRightPressed: step(1)
    readonly property Item it: at >= 0 && all.count > at ? all.itemAt(at) : null
    anchors.verticalCenter: parent?.verticalCenter
    width: row.width + 6
    height: 34
    radius: Theme.knob(34)
    color: Theme.raised
    Rectangle {
        property bool set: false
        x: 3 + (root.it?.x ?? 0)
        y: 3
        width: root.it?.width ?? 0
        height: 28
        radius: Theme.knob(28)
        color: Theme.chosen
        opacity: root.it ? 1 : 0
        Glide on x { time: 0.24 }
        Glide on width { time: 0.24 }
        Fade on opacity {}
    }
    Row {
        id: row
        x: 3
        height: parent.height
        Repeater {
            id: all
            model: root.values
            T.RadioButton {
                id: one
                required property var modelData
                required property int index
                text: modelData.text
                implicitWidth: words.implicitWidth + 24
                implicitHeight: 34
                hoverEnabled: true
                focusPolicy: index === Math.max(0, root.at) || activeFocus ? Qt.TabFocus : Qt.NoFocus
                checked: root.at === index
                onToggled: checked = Qt.binding(() => root.at === index)
                onClicked: Prefs.set(root.setting, modelData.value)
                Keys.onReturnPressed: click()
                background: Item { Rectangle { anchors { fill: parent; margins: 3 } color: "transparent"; radius: Theme.knob(28); Mark { on: one.visualFocus } } }
                contentItem: Item { Label { id: words; anchors.centerIn: parent; text: one.text; size: 13; strong: root.at === one.index; value: false; color: root.at === one.index || one.hovered ? Theme.ink : Theme.soft; Behavior on color { ColorAnimation { duration: Theme.t(180) } } } }
            }
        }
    }
}
