import QtQuick
import qs
import qs.parts

Rectangle {
    id: root
    property alias icon: icon.path
    property alias tone: icon.color
    property string text
    width: words.width + 52
    height: 38
    radius: 19
    color: Theme.card
    Icon { id: icon; x: 15; anchors.verticalCenter: parent.verticalCenter; size: 16 }
    Label { id: words; x: 38; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, 150); text: root.text; size: 13 }
}
