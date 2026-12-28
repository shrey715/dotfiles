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
    readonly property bool small: width < 200
    readonly property bool tall: height > 200
    readonly property bool disc: ["processor", "memory", "battery", "picture", "phone"].includes(kind) && small
    readonly property date now: clock.date
    radius: disc && Prefs.now.round >= 0.5 ? height / 2 : Theme.r(34)
    // Where the accent fills things, the small date is one of them.
    readonly property bool filled: Prefs.now.fillOn && kind === "date" && small
    color: filled ? Theme.second : Qt.alpha(Theme.ground, quiet ? 0.9 : bare ? 0 : Prefs.now.deskGlass)
    border { width: bare ? 0 : Theme.hair || 1; color: Theme.hair ? Theme.line : Qt.alpha(Theme.ink, 0.07) }
    readonly property bool bare: kind === "hero" && !quiet     // nothing behind it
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
