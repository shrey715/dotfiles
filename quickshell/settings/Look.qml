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
    readonly property var walls: ({ now: Prefs.wallpaper, folder: Walls.folder, all: Walls.files })
    Component.onCompleted: Walls.refresh()
    property var cursors: []

    Process { running: true; command: [Prefs.ask, "cursors"]; stdout: StdioCollector { onStreamFinished: { try { root.cursors = JSON.parse(text); } catch (e) {} } } }
    Process {
        id: other
        command: ["zenity", "--file-selection", "--title=Wallpaper", "--filename=" + root.walls.folder + "/", "--file-filter=Pictures | *.jpg *.jpeg *.png *.webp"]
        stdout: StdioCollector { onStreamFinished: if (text.trim()) root.chosen(text.trim()) }
    }
    property var chosen: null
    function choose(then: var): void { chosen = then; other.running = true; }
    function hang(path: string): void { Prefs.hang(path); }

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
                    Image { id: shot; anchors { fill: parent; margins: wall.on ? 5 : 0 } source: "file://" + wall.modelData; sourceSize: Qt.size(480, 270); fillMode: Image.PreserveAspectCrop; asynchronous: true; opacity: status === Image.Ready ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 220 } } Behavior on anchors.margins { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } } }
                    Rectangle { anchors.fill: parent; radius: Theme.r(wall.on ? 10 : 6); color: "transparent"; border { width: wall.on ? 2 : 0; color: Theme.second } }
                    scale: press.pressed ? 0.97 : 1
                    Behavior on scale { NumberAnimation { duration: 90 } }
                    opacity: wall.on || over.hovered ? 1 : 0.75
                    Behavior on opacity { NumberAnimation { duration: Theme.fast } }
                    Button {
                        property bool sure: false
                        anchors { right: parent.right; top: parent.top; margins: 8 }
                        size: 28
                        icon: Icons.close
                        on: sure
                        opacity: over.hovered && root.walls.all.length > 1 ? 1 : 0
                        visible: opacity > 0
                        onVisibleChanged: sure = false
                        onTapped: if (sure) Walls.drop(wall.modelData); else sure = true
                        Behavior on opacity { NumberAnimation { duration: Theme.fast } }
                    }
                    HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                    TapHandler { id: press; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.hang(wall.modelData) }
                }
            }
        }
        Line { name: "Mode"; Choice { setting: "wallMode"; values: [{ text: "Static", value: "one" }, { text: "Slideshow", value: "slides" }, { text: "Day and night", value: "day" }] } }
        Line { visible: Prefs.now.wallMode === "slides"; name: "Interval"; Choice { setting: "wallEvery"; values: [{ text: "5 min", value: 5 }, { text: "30 min", value: 30 }, { text: "1 hour", value: 60 }, { text: "1 day", value: 1440 }] } }
        Line { visible: Prefs.now.wallMode === "slides"; name: "Shuffle"; Flip { setting: "wallMix" } }
        Line { name: "Dissolve on change"; Flip { setting: "wallFade" } }
        Line {
            visible: Prefs.now.wallMode === "day"
            name: "Night, " + Prefs.hours.from + " to " + Prefs.hours.to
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
        title: "Desktop widgets"
        Line { name: "Tiles"; Pick { anchors.verticalCenter: parent.verticalCenter; text: "Arrange"; icon: Icons.sliders; onTapped: { Prefs.shown = false; Ui.arrange("desktop", ""); } } }
        Line { name: "Corner"; Choice { setting: "deskSpot"; values: [{ text: "Top left", value: "leftup" }, { text: "Top right", value: "rightup" }, { text: "Bottom left", value: "leftdown" }, { text: "Bottom right", value: "rightdown" }] } }
        Count { name: "Columns"; value: Tiles.columns; low: 2; high: Tiles.most((Quickshell.screens[0]?.width ?? 1920) / Prefs.now.deskSize, 112 / Prefs.now.deskSize); onChanged: value => Tiles.grow(value, Tiles.rows) }
        Count { name: "Rows"; value: Tiles.rows; high: Tiles.most((Quickshell.screens[0]?.height ?? 1080) / Prefs.now.deskSize, 130 / Prefs.now.deskSize); onChanged: value => Tiles.grow(Tiles.columns, value) }
        Level { name: "Size"; setting: "deskSize"; low: 0.6; high: 1.3; step: 0.05 }
        Level { name: "Opacity"; setting: "deskGlass"; low: 0; high: 1; step: 0.05 }
    }

    Group {
        title: "Quotes"
        Line { name: "New quote"; Choice { setting: "quoteEvery"; values: [{ text: "Daily", value: 0 }, { text: "Every 6 h", value: 360 }, { text: "Hourly", value: 60 }] } }
        Line { name: "Topic"; Choice { setting: "quoteKind"; values: [{ text: "Any", value: "" }, { text: "Wisdom", value: "wisdom" }, { text: "Success", value: "success" }, { text: "Humor", value: "humor" }, { text: "Life", value: "life" }, { text: "Art", value: "art" }] } }
        Line { name: "API Ninjas key"; Secret { anchors.verticalCenter: parent.verticalCenter; width: 260; hint: Quotes.keyed ? "Saved" : "Paste it here"; onAccepted: text => Quotes.keep(text) } }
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
                    Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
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
