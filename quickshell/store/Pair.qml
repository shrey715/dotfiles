pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs

// Apps beside each other, as many as there is room for
Grid {
    id: root
    property var apps: []
    property bool ranked: false
    columns: width > 900 ? 3 : width > 600 ? 2 : 1
    columnSpacing: 24
    Repeater { model: ScriptModel { values: root.apps; objectProp: "name" } Lockup { required property var modelData; required property int index; it: modelData; rank: root.ranked ? index + 1 : 0; width: (root.width - (root.columns - 1) * root.columnSpacing) / root.columns } }
}
