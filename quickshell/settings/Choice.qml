pragma ComponentBehavior: Bound

import QtQuick
import qs.parts
import qs.services

// A few values of one setting to choose from: [{ text, value }]
Row {
    id: root
    property string setting
    property var values: []
    height: parent?.height ?? 46
    spacing: 6
    Repeater {
        model: root.values
        Pick { required property var modelData; anchors.verticalCenter: parent?.verticalCenter; text: modelData.text; on: Prefs.now[root.setting] === modelData.value; onTapped: Prefs.set(root.setting, modelData.value) }
    }
}
