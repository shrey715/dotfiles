import QtQuick
import QtQuick.Templates as T
import qs

// A whole number to type, or to change by one: Qt's SpinBox, drawn our way. `asked` comes with the number once it is done.
T.SpinBox {
    id: root
    signal asked(number: int)
    implicitWidth: 116
    implicitHeight: 34
    leftPadding: 34
    rightPadding: 34
    editable: true
    focusPolicy: Qt.StrongFocus
    validator: IntValidator { bottom: root.from; top: root.to }
    onValueModified: asked(value)
    background: Rectangle { radius: Theme.knob(height); color: Theme.raised; border { width: 1.5; color: edit.activeFocus ? Theme.ink : "transparent"; Behavior on color { ColorAnimation { duration: Theme.fast } } } }
    contentItem: TextInput {
        id: edit
        text: root.displayText
        font { family: Theme.font; pixelSize: 14; weight: Font.DemiBold; features: ({ tnum: 1 }) }
        color: Theme.ink
        selectionColor: Theme.ink
        selectedTextColor: Theme.ground
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        selectByMouse: true
        readOnly: !root.editable
        validator: root.validator
        inputMethodHints: Qt.ImhDigitsOnly
        onActiveFocusChanged: if (activeFocus) Qt.callLater(selectAll)
    }
    component Key: Rectangle {
        property alias path: sign.path
        property bool over: false
        property bool held: false
        property bool can: true
        width: 28
        height: 28
        y: 3
        radius: Theme.knob(28)
        color: can && (over || held) ? Theme.mix(0.26) : "transparent"
        scale: held ? 0.9 : 1
        Hover on color {}
        Glide on scale { time: 0.14 }
        Icon { id: sign; anchors.centerIn: parent; size: 14; color: Theme.ink; opacity: parent.can ? 1 : 0.35 }
    }
    down.indicator: Key { x: 3; path: Icons.minus; over: root.down.hovered; held: root.down.pressed; can: root.value > root.from }
    up.indicator: Key { x: root.width - width - 3; path: Icons.plus; over: root.up.hovered; held: root.up.pressed; can: root.value < root.to }
}
