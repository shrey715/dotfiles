import QtQuick
import qs
import qs.services

// The way back from what was just deleted, in a panel
Row {
    property bool brief: false     // only the button
    visible: Undo.last !== null
    spacing: 12
    Label { anchors.verticalCenter: parent.verticalCenter; visible: !parent.brief; text: Undo.last?.text ?? ""; size: 13; color: Theme.soft }
    Pick { text: "Undo"; icon.name: Icons.undo; highlighted: true; onClicked: Undo.take() }
}
