import QtQuick
import qs
import qs.parts
import qs.services

Column {
    spacing: 22
    readonly property string spared: Game.on ? "Off in game mode" : Saver.on ? "Off in power saver" : ""
    readonly property var three: [[0, 0, 0.5, 1], [0.5, 0, 0.5, 0.5], [0.5, 0.5, 0.5, 0.5]]
    function layout(text: string, value: string, windows: var): var { return { text, windows, on: Prefs.now.layout === value, run: () => Prefs.set("layout", value) }; }
    function gaps(text: string, inner: int, outer: int): var { return { text, windows: three, gap: inner / 2, edge: outer / 3 - 3, on: Prefs.now.gapIn === inner && Prefs.now.gapOut === outer, run: () => Prefs.change({ gapIn: inner, gapOut: outer }) }; }
    function corners(text: string, value: int): var { return { text, windows: three, corner: value / 2, on: Prefs.now.corner === value, run: () => Prefs.set("corner", value) }; }
    Group {
        title: "Tiling layout"
        Drawn { values: [layout("Dwindle", "dwindle", [[0, 0, 0.5, 1], [0.5, 0, 0.5, 0.5], [0.5, 0.5, 0.25, 0.5], [0.75, 0.5, 0.25, 0.5]]), layout("Master", "master", [[0, 0, 0.56, 1], [0.56, 0, 0.44, 0.333], [0.56, 0.333, 0.44, 0.333], [0.56, 0.666, 0.44, 0.334]]), layout("Scrolling", "scrolling", [[0.24, 0, 0.52, 1], [-0.28, 0, 0.52, 1], [0.76, 0, 0.52, 1]]), layout("Monocle", "monocle", [[0, 0, 1, 1]])] }
    }
    Group {
        title: "Appearance"
        Label { x: 10; text: "Gaps"; topPadding: 6 }
        Drawn { values: [gaps("None", 0, 0), gaps("Tight", 4, 10), gaps("Comfortable", 8, 20), gaps("Wide", 14, 36)] }
        Label { x: 10; text: "Corners" }
        Drawn { values: [corners("Square", 0), corners("Small", 6), corners("Round", 10), corners("Large", 18)] }
        Level { name: "Inner gaps"; setting: "gapIn"; high: 30 }
        Level { name: "Outer gaps"; setting: "gapOut"; high: 60 }
        Level { name: "Border width"; setting: "border"; high: 8 }
        Level { name: "Corner radius"; setting: "corner"; high: 30 }
        Level { name: "Inactive opacity"; setting: "fade"; low: 0.3; high: 1; step: 0.05 }
        Line { name: "Dim inactive windows"; Flip { setting: "dim" } }
        Line { name: "Blur"; note: Prefs.now.blur ? spared : ""; Flip { setting: "blur" } }
        Line { name: "Shadows"; note: Prefs.now.shadow ? spared : ""; Flip { setting: "shadow" } }
    }
    Group {
        title: "Behavior"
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
