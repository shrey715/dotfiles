import QtQuick
import Quickshell
import qs
import qs.services

// The question in a window of its own, when no file manager is open to ask in
FloatingWindow {
    id: root
    title: "Replace or skip"
    property bool dir: Jobs.asking?.ask?.dir ?? false
    implicitWidth: 500
    implicitHeight: 360
    color: Theme.ground
    visible: true
    onClosed: Jobs.asking?.cancel()
    Question { id: body; anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter } focus: true }
    Shortcut { sequence: "Escape"; onActivated: Jobs.asking?.cancel() }
}
