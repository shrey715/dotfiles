import QtQuick
import QtQuick.Templates as T
import qs

// A box for several lines: Qt's TextArea in a Flickable, which keeps the cursor in sight. Ctrl+Enter is `accepted`.
Flickable {
    id: root
    property alias text: edit.text
    property alias placeholderText: edit.placeholderText
    property alias input: edit
    property bool code: false
    property int lines: 4
    signal accepted
    height: lines * 20 + 22
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    Free { view: root }
    T.ScrollBar.vertical: Rail {}
    Rectangle { parent: root; z: -2; anchors.fill: parent; radius: Theme.r(13); color: Theme.raised; border { width: 1.5; color: edit.activeFocus ? Theme.ink : "transparent"; Behavior on color { ColorAnimation { duration: Theme.fast } } } }
    T.TextArea.flickable: T.TextArea {
        id: edit
        padding: 11
        leftPadding: 14
        rightPadding: 14
        wrapMode: TextEdit.Wrap
        textFormat: TextEdit.PlainText
        color: Theme.ink
        selectionColor: Theme.ink
        selectedTextColor: Theme.ground
        placeholderTextColor: Qt.alpha(Theme.soft, 0.75)
        font { family: root.code ? Theme.mono : Theme.font; pixelSize: 14 }
        // Tab goes on to the next one, as in every other box.
        Keys.onTabPressed: nextItemInFocusChain().forceActiveFocus(Qt.TabFocusReason)
        Keys.onBacktabPressed: nextItemInFocusChain(false).forceActiveFocus(Qt.BacktabFocusReason)
        Keys.onPressed: event => { if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && event.modifiers & Qt.ControlModifier) { event.accepted = true; root.accepted(); } }
        Label { visible: !edit.text; x: edit.leftPadding; y: edit.topPadding; text: edit.placeholderText; color: edit.placeholderTextColor }
    }
}
