pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

// One tile of the desktop. `kind` says what is in it (services/Tiles.qml).
Rectangle {
    id: root
    property string kind
    property bool live: true          // it can be seen
    property bool quiet: false        // while arranging: nothing in it can be clicked
    property int across: 2            // its size in cells
    property int down: 1
    property bool moving: false       // while arranging, another size comes smoothly
    // What is in it goes by these. They change when it has faded out, and then it comes back in its new form.
    property bool small: across === 1
    property bool broad: across > 2
    property bool tall: down > 1
    readonly property string form: across + " " + down
    property string shown: ""
    Component.onCompleted: { shown = form; reform(); }
    onFormChanged: if (!shown) return; else if (moving) swap.restart(); else reform()
    function reform(): void { shown = form; small = across === 1; broad = across > 2; tall = down > 1; }
    SequentialAnimation {
        id: swap
        NumberAnimation { target: inside; property: "opacity"; to: 0; duration: 110; easing.type: Easing.OutQuad }
        ScriptAction { script: root.reform() }
        NumberAnimation { target: inside; property: "opacity"; to: 1; duration: 230; easing.type: Easing.InOutQuad }
    }
    readonly property bool disc: ["processor", "memory", "battery", "picture", "phone"].includes(kind) && small
    readonly property date now: clock.date
    radius: disc && Prefs.now.round >= 0.5 ? height / 2 : Theme.r(34)
    Behavior on radius { enabled: root.moving; NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }

    // ---- its colors. They have the names of the theme, so whatever is drawn in it can take this as its `scheme`.

    property var spot: ({})            // from services/Tiles.qml: { fill, ink, tint } besides its place
    readonly property string fill: spot.fill ?? (kind === "hero" ? "none" : Prefs.now.fillOn && kind === "date" && small ? "accent" : "")
    readonly property bool bare: fill === "none" && !quiet         // nothing behind it. While arranging there always is.
    readonly property color hue: spot.tint ?? Theme.second
    readonly property color base: ({ dark: Theme.deep, light: Theme.pale, accent: hue })[fill] ?? (fill.startsWith("#") ? fill : Theme.ground)
    // The text you chose, unless it couldn't be read on this
    readonly property color wish: spot.ink === "dark" ? Theme.deep : Theme.pale
    readonly property bool clear: spot.ink !== undefined && (bare || Math.abs(Theme.weight(wish) - Theme.weight(base)) > 0.25)
    readonly property color ink: clear ? wish : !bare ? fill === "" || fill === "none" ? Theme.ink : Theme.over(base)
        : Walls.inkAt((spot.x ?? 0) / Tiles.columns, (spot.y ?? 0) / Tiles.rows, across / Tiles.columns, down / Tiles.rows)
    readonly property color ground: bare ? ink === Theme.pale ? Theme.deep : Theme.pale : base
    readonly property color second: fill === "accent" ? ink === Theme.pale ? Theme.deep : Theme.pale : hue
    readonly property color alert: second
    readonly property color soft: bare ? Qt.alpha(ink, 0.76) : mix(0.64)
    readonly property color raised: bare ? Qt.alpha(ground, 0.5) : mix(0.155)
    readonly property color accent: Prefs.now.fillOn && fill !== "accent" ? second : ink
    readonly property bool light: Theme.weight(ground) > Theme.weight(ink)
    function mix(part: real): color { return Qt.rgba(ground.r + (ink.r - ground.r) * part, ground.g + (ink.g - ground.g) * part, ground.b + (ink.b - ground.b) * part, 1); }

    color: bare ? Qt.alpha(ground, 0) : Qt.alpha(base, quiet ? 0.9 : fill === "accent" || fill.startsWith("#") ? 1 : Prefs.now.deskGlass)
    Behavior on color { ColorAnimation { duration: 220 } }
    border { width: bare ? 0 : Theme.hair || 1; color: Theme.hair ? Theme.line : Qt.alpha(ink, 0.07) }

    // Under what is in it, which only takes the left button
    signal asked(x: real, y: real)
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.RightButton; onClicked: mouse => { const p = mapToItem(null, mouse.x, mouse.y); root.asked(p.x, p.y); } }

    SystemClock { id: clock; enabled: root.live; precision: root.kind === "clock" ? SystemClock.Seconds : SystemClock.Minutes }

    // What is in it, by the name of its file
    readonly property string file: ({ processor: "Ring", memory: "Ring", battery: "Ring", phone: "Ring" })[kind] ?? kind.charAt(0).toUpperCase() + kind.slice(1)
    onFileChanged: inside.fill()
    Loader {
        id: inside
        anchors.fill: parent
        enabled: !root.quiet
        function fill(): void { if (root.kind) setSource(Qt.resolvedUrl("tiles/" + root.file + "Tile.qml"), { tile: root }); }
        Component.onCompleted: fill()
    }
}
