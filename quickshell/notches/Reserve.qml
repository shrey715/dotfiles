import Quickshell
import qs
import qs.services

// Keeps windows out from under the notches. Where those hide while there are windows, the windows get the room.
PanelWindow {
    id: root
    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.bar
    exclusiveZone: ["room", "always"].includes(Hide.bar(root.screen)) ? 0 : Theme.bar
    color: "transparent"
    mask: Region {}
}
