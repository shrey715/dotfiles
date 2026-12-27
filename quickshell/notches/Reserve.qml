import Quickshell
import qs

// Keeps windows out from under the notches.
PanelWindow {
    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.bar
    exclusiveZone: Theme.bar
    color: "transparent"
    mask: Region {}
}
