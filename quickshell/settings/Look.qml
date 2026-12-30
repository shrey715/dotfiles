pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.parts
import qs.services

Column {
    id: root
    spacing: 22
    readonly property var walls: ({ now: Paper.now, folder: Walls.folder, all: Walls.files })
    Component.onCompleted: Walls.refresh()
    property var cursors: []

    Process { running: true; command: [Prefs.ask, "cursors"]; stdout: StdioCollector { onStreamFinished: { try { root.cursors = JSON.parse(text); } catch (e) {} } } }
    Process {
        id: other
        command: [Prefs.files, "--title=Wallpaper", "--filename=" + root.walls.folder + "/", "--file-filter=Pictures | *.jpg *.jpeg *.png *.webp"]
        stdout: StdioCollector { onStreamFinished: if (text.trim()) root.chosen(text.trim()) }
    }
    property var chosen: null
    function choose(then: var): void { chosen = then; other.running = true; }
    function hang(path: string): void { Paper.hang(path); }

    Group {
        title: "Wallpaper"
        gap: 12
        Grid {
            id: grid
            width: parent.width
            columns: 3
            spacing: 10
            Repeater {
                model: ScriptModel { values: root.walls.all }
                Item {
                    id: wall
                    required property string modelData
                    readonly property bool on: root.walls.now === modelData
                    width: (grid.width - 20) / 3
                    height: width * 9 / 16
                    Rectangle { anchors.fill: parent; radius: Theme.r(16); color: Theme.raised }
                    Image { id: shot; anchors { fill: parent; margins: wall.on ? 5 : 0 } source: "file://" + wall.modelData; sourceSize: Qt.size(480, 270); fillMode: Image.PreserveAspectCrop; asynchronous: true; opacity: status === Image.Ready ? 1 : 0; Fade on opacity { come: 200 } Glide on anchors.margins {} }
                    Rectangle { anchors.fill: parent; radius: Theme.r(wall.on ? 10 : 6); color: "transparent"; border { width: wall.on ? 2 : 0; color: Theme.second } }
                    scale: press.pressed ? 0.97 : 1
                    Glide on scale { time: 0.14 }
                    opacity: wall.on || over.hovered ? 1 : 0.75
                    Fade on opacity {}
                    Button {
                        anchors { right: parent.right; top: parent.top; margins: 8 }
                        size: 28
                        icon: Icons.close
                        opacity: over.hovered && root.walls.all.length > 1 ? 1 : 0
                        visible: opacity > 0
                        onTapped: Walls.drop(wall.modelData)
                        Fade on opacity {}
                    }
                    HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                    TapHandler { id: press; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.hang(wall.modelData) }
                }
            }
        }
        Entry {
            id: place
            width: parent.width
            icon: Icons.hand
            name: "Position"
            note: Paper.now in Prefs.now.wallCrops ? "Your part of the picture" : "Centered"
            onTapped: open = !open
            Loader { width: parent.width; active: place.open; sourceComponent: CropView {} }
        }
        Line { name: "Rain and snow"; note: Prefs.now.wallWeather && !Power.plugged ? "Not on battery" : ""; Choice { setting: "wallWeather"; values: [{ text: "Off", value: "" }, { text: "As outside", value: "live" }, { text: "Rain", value: "rain" }, { text: "Snow", value: "snow" }] } }
        Line { name: "Mode"; Choice { setting: "wallMode"; values: [{ text: "Static", value: "one" }, { text: "Slideshow", value: "slides" }, { text: "Day and night", value: "day" }] } }
        Line { visible: Prefs.now.wallMode === "slides"; name: "Interval"; Choice { setting: "wallEvery"; values: [{ text: "5 min", value: 5 }, { text: "30 min", value: 30 }, { text: "1 hour", value: 60 }, { text: "1 day", value: 1440 }] } }
        Line { visible: Prefs.now.wallMode === "slides"; name: "Shuffle"; Flip { setting: "wallMix" } }
        Line { name: "Dissolve on change"; idle: !Prefs.now.pace; note: idle ? "All animations are off" : ""; Flip { setting: "wallFade" } }
        Line {
            visible: Prefs.now.wallMode === "day"
            name: "Night, " + Night.hours.from + " to " + Night.hours.to
            picture: Prefs.now.wallNight ? "file://" + Prefs.now.wallNight : ""
            Pick { anchors.verticalCenter: parent.verticalCenter; text: Prefs.now.wallNight ? "Change" : "Choose"; onTapped: root.choose(f => Prefs.set("wallNight", f)) }
        }
        Repeater {
            model: Quickshell.screens.length > 1 ? Quickshell.screens : []
            Line {
                id: own
                required property var modelData
                readonly property string file: Prefs.now.wallScreens[modelData.name] ?? ""
                function put(f: string): void { const next = Object.assign({}, Prefs.now.wallScreens); if (f) next[modelData.name] = f; else delete next[modelData.name]; Prefs.set("wallScreens", next); }
                name: modelData.name.startsWith("eDP") ? "Laptop only" : "Only " + (modelData.model || modelData.name)
                picture: file ? "file://" + file : ""
                Button { visible: own.file !== ""; anchors.verticalCenter: parent.verticalCenter; size: 30; icon: Icons.close; onTapped: own.put("") }
                Pick { anchors.verticalCenter: parent.verticalCenter; text: own.file ? "Change" : "Choose"; onTapped: root.choose(f => own.put(f)) }
            }
        }
        Row {
            spacing: 6
            Pick { text: "Gallery"; icon: Icons.picture; onTapped: { Prefs.shown = false; Ui.toggle("walls", ""); } }
            Pick { visible: Prefs.now.wallMode === "slides"; text: "Next"; icon: Icons.next; onTapped: { Walls.next(); } }
            Pick { text: "Add"; icon: Icons.plus; onTapped: Walls.add(f => { if (f) root.hang(f); }) }
            Pick { text: "Set as login background"; icon: Icons.lock; onTapped: Launch.app(["kitty", "--title", "Login screen", "sh", "-c", '"$(readlink -f ~/.config/quickshell)/../sddm/install.sh"; read -r _'], "kitty", "") }
        }
    }

    Group {
        title: "Cursor"
        gap: 8
        Grid {
            id: arrows
            width: parent.width
            columns: 4
            spacing: 8
            Repeater {
                model: root.cursors
                Rectangle {
                    id: tile
                    required property var modelData
                    readonly property bool on: Prefs.now.cursor === modelData.id
                    width: (arrows.width - 24) / 4
                    height: 104
                    radius: Theme.r(on ? 26 : 16)
                    color: on ? "#4a4a48" : hover.hovered ? "#3a3a38" : Theme.raised
                    border { width: on ? 2 : 0; color: Theme.second }
                    Behavior on color { ColorAnimation { duration: Theme.fast } }
                    Glide on radius {}
                    Image { anchors { horizontalCenter: parent.horizontalCenter } y: 16; width: 44; height: 44; source: tile.modelData.picture; fillMode: Image.PreserveAspectFit }
                    Label { anchors.horizontalCenter: parent.horizontalCenter; y: 72; width: Math.min(implicitWidth, parent.width - 16); text: tile.modelData.name.replace(/^Bibata /, ""); size: 12; strong: tile.on }
                    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: Prefs.set("cursor", tile.modelData.id) }
                }
            }
        }
        Line { name: "Size"; Choice { setting: "cursorSize"; values: [{ text: "Small", value: 20 }, { text: "Medium", value: 24 }, { text: "Large", value: 32 }, { text: "Extra large", value: 48 }] } }
        Line { name: "Shake to locate"; Flip { setting: "cursorShake" } }
        Line { name: "Hide when idle"; Choice { setting: "cursorHide"; values: [{ text: "Never", value: 0 }, { text: "3 s", value: 3 }, { text: "5 s", value: 5 }, { text: "15 s", value: 15 }] } }
    }
}
