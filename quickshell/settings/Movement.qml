import QtQuick
import qs
import qs.services

Column {
    id: root
    spacing: 22
    readonly property var paces: [{ text: "Fast", value: 0.5 }, { text: "Normal", value: 1 }, { text: "Slow", value: 1.7 }]
    readonly property var ways: [{ text: "Zoom", value: "popin" }, { text: "Slide", value: "slide" }, { text: "Unfold", value: "gnomed" }, { text: "Fade", value: "fade" }]
    Group { Line { name: "All animations"; note: Game.on ? "Off in game mode" : ""; Choice { setting: "pace"; values: [{ text: "Off", value: 0 }, { text: "Fast", value: 0.6 }, { text: "Normal", value: 1 }, { text: "Slow", value: 1.7 }] } } }
    Group {
        title: "Windows"
        idle: Prefs.now.pace > 0 ? "" : "All animations are off"
        Line { name: "Open"; Choice { setting: "animOpen"; values: root.ways } }
        Line { name: "Close"; Choice { setting: "animClose"; values: root.ways } }
        Line { name: "Speed"; Choice { setting: "animWindowPace"; values: root.paces } }
    }
    Group {
        title: "Workspaces"
        idle: Prefs.now.pace > 0 ? "" : "All animations are off"
        Line { name: "Transition"; Choice { setting: "animSpaces"; values: [{ text: "Slide", value: "slide" }, { text: "Slide up", value: "slidevert" }, { text: "Slide and fade", value: "slidefade" }, { text: "Fade", value: "fade" }] } }
        Line { name: "Speed"; Choice { setting: "animSpacePace"; values: root.paces } }
    }
}
