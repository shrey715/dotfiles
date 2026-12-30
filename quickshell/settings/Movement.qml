pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.parts
import qs.services

Column {
    id: root
    spacing: 34
    readonly property var paces: [{ text: "Fast", value: 0.5 }, { text: "Normal", value: 1 }, { text: "Slow", value: 1.7 }]
    readonly property var ways: [{ text: "Zoom", value: "popin" }, { text: "Slide", value: "slide" }, { text: "Unfold", value: "gnomed" }, { text: "Fade", value: "fade" }]
    // A window on its way: where it comes from is pale, and where it is going is solid.
    component Way: Item {
        id: way
        property var from: [0, 0, 64, 40]
        property var to: [0, 0, 64, 40]
        property bool leaves: false
        property real pale: 0.28
        width: 96; height: 56
        Rectangle { x: 16 + way.from[0]; y: 8 + way.from[1]; width: way.from[2]; height: way.from[3]; radius: Theme.pic(8); color: Qt.alpha(Theme.ink, way.leaves ? 0.75 : way.pale) }
        Rectangle { x: 16 + way.to[0]; y: 8 + way.to[1]; width: way.to[2]; height: way.to[3]; radius: Theme.pic(8); color: Qt.alpha(Theme.ink, way.leaves ? way.pale : 0.75) }
    }
    Component { id: zoomIn; Way { to: [12, 8, 40, 24]; from: [0, 0, 64, 40]; leaves: false; pale: 0.3 } }
    Component { id: slideIn; Way { from: [0, 26, 64, 24]; to: [0, -4, 64, 40] } }
    Component { id: openUp; Way { from: [0, 0, 64, 40]; to: [0, 17, 64, 6] } }
    Component { id: fadeIn; Way { from: [-7, -4, 64, 40]; to: [7, 4, 64, 40]; pale: 0.2 } }
    Component { id: beside; Way { from: [-32, 0, 44, 40]; to: [20, 0, 60, 40]; pale: 0.4 } }
    Component { id: above; Way { from: [0, -14, 64, 24]; to: [0, 14, 64, 34]; pale: 0.4 } }
    Component { id: besidePale; Way { from: [-14, 0, 44, 40]; to: [20, 0, 60, 40]; pale: 0.16 } }
    readonly property var opens: [zoomIn, slideIn, openUp, fadeIn]
    readonly property var closes: opens
    readonly property var turns: [beside, above, besidePale, fadeIn]
    Group { Line { name: "All animations"; note: Game.on ? "Off in game mode" : ""; Choice { setting: "pace"; values: [{ text: "Off", value: 0 }, { text: "Fast", value: 0.6 }, { text: "Normal", value: 1 }, { text: "Slow", value: 1.7 }] } } }
    Group {
        title: "Windows"
        idle: Prefs.now.pace > 0 ? "" : "All animations are off"
        Label { text: "Open"; topPadding: 6 }
        Samples { values: root.ways.map((w, i) => ({ text: w.text, draw: root.opens[i], on: Prefs.now.animOpen === w.value, run: () => Prefs.set("animOpen", w.value) })) }
        Label { text: "Close" }
        Samples { values: root.ways.map((w, i) => ({ text: w.text, draw: root.closes[i], on: Prefs.now.animClose === w.value, run: () => Prefs.set("animClose", w.value) })) }
        Line { name: "Speed"; Choice { setting: "animWindowPace"; values: root.paces } }
    }
    Group {
        title: "Workspaces"
        idle: Prefs.now.pace > 0 ? "" : "All animations are off"
        Samples { values: [["Slide", "slide"], ["Slide up", "slidevert"], ["Slide and fade", "slidefade"], ["Fade", "fade"]].map((w, i) => ({ text: w[0], draw: root.turns[i], on: Prefs.now.animSpaces === w[1], run: () => Prefs.set("animSpaces", w[1]) })) }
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
