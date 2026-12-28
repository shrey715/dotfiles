import QtQuick
import qs
import qs.parts

// A whole number that goes up and down.
Line {
    id: root
    property int value
    property int low: 1
    property int high: 10
    signal changed(value: int)
    Button { anchors.verticalCenter: parent.verticalCenter; size: 30; icon: Icons.minus; enabledHere: root.value > root.low; onTapped: root.changed(root.value - 1) }
    Label { anchors.verticalCenter: parent.verticalCenter; width: 40; horizontalAlignment: Text.AlignHCenter; strong: true; text: root.value }
    Button { anchors.verticalCenter: parent.verticalCenter; size: 30; icon: Icons.plus; enabledHere: root.value < root.high; onTapped: root.changed(root.value + 1) }
}
