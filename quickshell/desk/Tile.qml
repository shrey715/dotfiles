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
    // Where the accent fills things, the small date is one of them.
    readonly property bool filled: Prefs.now.fillOn && kind === "date" && small
    color: filled ? Theme.second : Qt.alpha(Theme.ground, quiet ? 0.9 : bare ? 0 : Prefs.now.deskGlass)
    Behavior on color { enabled: root.moving; ColorAnimation { duration: 240 } }
    border { width: bare ? 0 : Theme.hair || 1; color: Theme.hair ? Theme.line : Qt.alpha(Theme.ink, 0.07) }
    readonly property bool bare: kind === "hero" && !quiet && !Prefs.now.heroBack     // nothing behind it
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
