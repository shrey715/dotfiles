import QtQuick
import qs
import qs.parts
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
    Group {
        title: "One by one"
        idle: Prefs.now.pace > 0 ? "" : "All animations are off"
        component Move: Line {
            id: move
            required property string what
            Switch { anchors.verticalCenter: parent?.verticalCenter; on: !Prefs.now.animOff.includes(move.what); onToggled: Prefs.set("animOff", on ? [...Prefs.now.animOff, move.what] : Prefs.now.animOff.filter(a => a !== move.what)) }
        }
        Move { name: "Opening windows"; what: "open" }
        Move { name: "Closing windows"; what: "close" }
        Move { name: "Moving windows"; what: "move" }
        Move { name: "Changing workspaces"; what: "spaces" }
        Move { name: "Panels of the bar"; what: "panels" }
        Move { name: "Buttons that fill up"; what: "fill" }
        Move { name: "Rolling clock digits"; what: "digits" }
        Move { name: "Quick look"; what: "look" }
        Move { name: "Lock screen clock"; what: "lock" }
        Move { name: "Screenshot highlight"; what: "shot" }
        Line { name: "Wallpaper dissolve"; Flip { setting: "wallFade" } }
    }
}
