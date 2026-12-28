import QtQuick
import qs
import qs.parts
import qs.services

Column {
    spacing: 22
    Group {
        title: "Appearance"
        Level { name: "Inner gaps"; setting: "gapIn"; high: 30 }
        Level { name: "Outer gaps"; setting: "gapOut"; high: 60 }
        Level { name: "Border width"; setting: "border"; high: 8 }
        Level { name: "Corner radius"; setting: "corner"; high: 30 }
        Level { name: "Inactive opacity"; setting: "fade"; low: 0.3; high: 1; step: 0.05 }
        Line { name: "Dim inactive windows"; Flip { setting: "dim" } }
        Line { name: "Blur"; Flip { setting: "blur" } }
        Line { name: "Shadows"; Flip { setting: "shadow" } }
    }
    Group {
        title: "Behavior"
        Line { name: "Tiling layout"; Choice { setting: "layout"; values: [{ text: "Dwindle", value: "dwindle" }, { text: "Master", value: "master" }, { text: "Scrolling", value: "scrolling" }, { text: "Monocle", value: "monocle" }] } }
        Line { name: "Focus"; Choice { setting: "follow"; values: [{ text: "Follows pointer", value: 1 }, { text: "On click", value: 2 }] } }
        Line { name: "Magnetic edges"; Flip { setting: "snap" } }
        Line { name: "Resize by border"; Flip { setting: "edges" } }
    }
    Group {
        title: "Snapping"
        Line { name: "Snap to screen edges"; Flip { setting: "edgeSnap" } }
        Line { name: "Show layouts while dragging"; Flip { setting: "snapStrip" } }
        Line { name: "Offer windows for the free side"; Flip { setting: "snapAssist" } }
        Line { name: "Resize neighbors together"; Flip { setting: "snapLink" } }
    }
}
