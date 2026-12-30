import QtQuick
import qs

// A box to type in. `lines` above 1 makes it taller and lets Enter start a new line.
Rectangle {
    id: root
    property alias text: edit.text
    property string hint
    property int lines: 1
    property bool code: false
    property alias input: edit
    signal accepted

    height: lines > 1 ? lines * 20 + 22 : 40
    radius: lines > 1 ? Theme.r(13) : Theme.knob(height)
    color: Theme.raised
    border { width: 1.5; color: edit.activeFocus ? Theme.ink : "transparent"; Behavior on color { ColorAnimation { duration: Theme.fast } } }

    Flickable {
        id: view
        anchors { fill: parent; leftMargin: 14; rightMargin: 14; topMargin: root.lines > 1 ? 11 : 0; bottomMargin: root.lines > 1 ? 11 : 0 }
        contentWidth: width
        contentHeight: edit.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        TextEdit {
            id: edit
            width: view.width
            height: Math.max(implicitHeight, view.height)
            verticalAlignment: root.lines > 1 ? Text.AlignTop : Text.AlignVCenter
            wrapMode: root.lines > 1 ? TextEdit.Wrap : TextEdit.NoWrap
            color: Theme.ink
            selectionColor: Theme.ink
            selectedTextColor: Theme.ground
            selectByMouse: true
            activeFocusOnTab: true
            textFormat: TextEdit.PlainText
            font { family: root.code ? Theme.mono : Theme.font; pixelSize: 14 }
            onCursorRectangleChanged: {
                if (cursorRectangle.y < view.contentY) view.contentY = cursorRectangle.y;
                else if (cursorRectangle.y + cursorRectangle.height > view.contentY + view.height) view.contentY = cursorRectangle.y + cursorRectangle.height - view.height;
            }
            Keys.onPressed: event => {
                const enter = event.key === Qt.Key_Return || event.key === Qt.Key_Enter;
                if (event.key === Qt.Key_Tab) nextItemInFocusChain().forceActiveFocus();
                else if (event.key === Qt.Key_Backtab) nextItemInFocusChain(false).forceActiveFocus();
                else if (enter && (root.lines === 1 || event.modifiers & Qt.ControlModifier)) root.accepted();
                else return;
                event.accepted = true;
            }
            Label { visible: !edit.text; anchors.verticalCenter: root.lines > 1 ? undefined : parent.verticalCenter; text: root.hint; color: Qt.alpha(Theme.soft, 0.75) }
        }
    }
    HoverHandler { cursorShape: Qt.IBeamCursor }
}
