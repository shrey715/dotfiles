pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.desk
import qs.notches
import qs.parts
import qs.services
import qs.settings

// Arranging by dragging: the pieces of the top bar, the tiles of the desktop and the cards of the dashboard, each
// where it really is. What isn't used waits in the tray at the bottom.
PanelWindow {
    id: root
    required property string monitor
    readonly property bool on: Ui.open === "arrange" && Ui.screen === monitor
    readonly property string page: Ui.page          // bar, desktop, dashboard
    property bool ready: false
    signal gone()
    visible: on || board.opacity > 0
    onVisibleChanged: if (!visible) gone()
    Component.onCompleted: ready = true
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "arrange"
    WlrLayershell.keyboardFocus: on ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // What is being carried, from the bar or out of the tray
    property string held: ""
    property point at
    function carry(kind: string, x: real, y: real): void {
        held = kind;
        at = Qt.point(x, y);
        if (page === "bar") strip.aim(x, y);
        if (page === "desktop") { const p = grid.mapFromItem(null, x, y); grid.held = kind; grid.aim = grid.under(p.x, p.y, kind); }
    }
    function put(): void {
        const kind = held;
        held = "";
        if (page === "bar") strip.put(kind);
        if (page === "desktop") { const to = grid.aim, near = to.x > -2 && to.y > -2 && to.x < Tiles.columns + 1 && to.y < Tiles.rows + 1; grid.held = ""; if (near) Tiles.add(kind, to.x, to.y); }
    }

    Item {
        id: board
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: Ui.close()
        opacity: root.on && root.ready ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 180 } }
        Rectangle { anchors.fill: parent; color: Theme.ground; opacity: 0.5 }
        MouseArea { anchors.fill: parent; onClicked: Ui.close() }

        Loader { active: root.visible && root.page === "desktop"; sourceComponent: Item { Component.onCompleted: { Machine.watchers++; Disks.watchers++; Media.watchers++; } Component.onDestruction: { Machine.watchers--; Disks.watchers--; Media.watchers--; } } }
        TileGrid {
            id: grid
            visible: root.page === "desktop"
            arranging: true
            live: visible
        }
        ArrangeBar {
            id: strip
            visible: root.page === "bar"
            width: parent.width
            carried: root.held
            onLifted: (kind, x, y) => root.carry(kind, x, y)
            onPut_down: root.put()
        }

        // ---- the tray

        component Chip: Rectangle {
            id: chip
            property string kind
            property string name
            property string icon
            signal tapped
            width: words.implicitWidth + 52
            height: 40
            radius: Theme.r(14)
            opacity: root.held === kind ? 0.35 : 1
            color: over.hovered ? Qt.lighter(Theme.raised, 1.35) : Theme.raised
            Behavior on color { ColorAnimation { duration: Theme.fast } }
            Icon { x: 13; anchors.verticalCenter: parent.verticalCenter; path: chip.icon; size: 17 }
            Label { id: words; x: 38; anchors.verticalCenter: parent.verticalCenter; text: chip.name; size: 13; strong: true }
            HoverHandler { id: over; cursorShape: Qt.OpenHandCursor }
            TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: chip.tapped() }
            DragHandler {
                target: null
                cursorShape: Qt.ClosedHandCursor
                enabled: root.page !== "dashboard"
                onCentroidChanged: if (active) root.carry(chip.kind, centroid.scenePosition.x, centroid.scenePosition.y)
                onActiveChanged: if (!active && root.held) root.put()
            }
        }
        Notch {
            id: tray
            below: true
            anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
            // On the desktop the tiles need the room when they are at the bottom.
            anchors.horizontalCenterOffset: root.page === "desktop" && !Tiles.high ? (Tiles.right ? -1 : 1) * Math.min(Math.max(0, (56 + grid.implicitWidth * grid.scale + 60 + width / 2) - parent.width / 2), (parent.width - width) / 2 - 30) : 0
            Behavior on anchors.horizontalCenterOffset { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
            bodyWidth: inside.width + 32
            // Out of the way while a tile is carried, and when you fold it
            property bool folded: false
            readonly property bool low: folded || root.page === "desktop" && grid.held !== "" && root.held === ""
            bodyHeight: low ? 66 : inside.height + 30
            corner: 38
            MouseArea { anchors.fill: parent }

            Column {
                id: inside
                x: 16; y: 16
                width: ({ bar: 1080, desktop: 560 })[root.page] ?? Math.max(760, cards.width)
                spacing: 12
                Item {
                    width: parent.width
                    height: 36
                    Row { x: 4; spacing: 6; Repeater { model: [["bar", "Top bar"], ["desktop", "Desktop"], ["dashboard", "Dashboard"]]; Pick { required property var modelData; height: 36; text: modelData[1]; on: root.page === modelData[0]; onTapped: Ui.page = modelData[0] } } }
                    Row {
                        anchors { right: parent.right; rightMargin: 4 }
                        spacing: 6
                        Button { size: 36; icon: tray.folded ? Icons.up : Icons.down; onTapped: tray.folded = !tray.folded }
                        Pick { height: 36; text: "Reset"; onTapped: { const names = ({ bar: ["barSides", "barTitle", "barMusic", "barOrder", "barHide"], desktop: ["deskTiles", "deskColumns", "deskRows", "deskSpot", "deskSize", "deskGlass"], dashboard: ["boardCards"] })[root.page]; for (const n of names) Prefs.set(n, Prefs.standard[n]); } }
                        Pick { height: 36; text: "Done"; on: true; onTapped: Ui.close() }
                    }
                }
                // Where the tiles are, how many fit, and how they look
                Rectangle {
                    visible: root.page === "desktop"
                    width: parent.width
                    height: 212
                    radius: Theme.r(26)
                    color: Theme.card; border { width: Theme.hair; color: Theme.line }
                    Rectangle {
                        x: 18; y: 18
                        width: 188
                        height: 176
                        radius: Theme.r(16)
                        color: Theme.ground
                        Repeater {
                            model: ["leftup", "rightup", "leftdown", "rightdown"]
                            Rectangle {
                                id: spot
                                required property string modelData
                                readonly property bool on: Prefs.now.deskSpot === modelData
                                x: modelData.startsWith("right") ? 98 : 10
                                y: modelData.endsWith("up") ? 10 : 92
                                width: 80; height: 74; radius: Theme.r(10)
                                color: on ? Theme.accent : over.hovered ? Qt.lighter(Theme.raised, 1.35) : Theme.raised
                                Behavior on color { ColorAnimation { duration: Theme.fast } }
                                HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                                TapHandler { onTapped: Prefs.set("deskSpot", spot.modelData) }
                            }
                        }
                    }
                    Column {
                        x: 218; y: 14; width: parent.width - x - 8
                        Count { name: "Columns"; value: Tiles.columns; low: 2; high: Tiles.most(root.width / Prefs.now.deskSize, 112 / Prefs.now.deskSize); onChanged: value => Tiles.grow(value, Tiles.rows) }
                        Count { name: "Rows"; value: Tiles.rows; high: Tiles.most(root.height / Prefs.now.deskSize, 130 / Prefs.now.deskSize); onChanged: value => Tiles.grow(Tiles.columns, value) }
                        Level { wide: 190; name: "Size"; setting: "deskSize"; low: 0.6; high: 1.3; step: 0.05 }
                        Level { wide: 190; name: "Opacity"; setting: "deskGlass"; low: 0; high: 1; step: 0.05 }
                    }
                }
                Board { id: cards; visible: root.page === "dashboard" && root.on; quiet: true }
                Row {
                    spacing: 12
                    Rectangle {
                        width: root.page === "bar" ? 612 : inside.width
                        height: Math.max(root.page === "bar" ? 188 : 0, chips.height + 36)
                        visible: root.page !== "dashboard" || spare.length > 0
                        readonly property var spare: chips.spare
                        radius: Theme.r(26)
                        color: root.held && root.page === "bar" && !strip.gap ? Theme.raised : Theme.card
                        Behavior on color { ColorAnimation { duration: Theme.fast } }
                        Flow {
                            id: chips
                            readonly property var spare: root.page === "bar" ? strip.spare : root.page === "desktop" ? Tiles.spare.map(k => ({ kind: k, name: Tiles.kinds[k].name, icon: Tiles.kinds[k].icon }))
                                : [["today", "Today", Icons.list], ["weather", "Weather", Icons.partly], ["system", "System", Icons.pulse], ["network", "Network", Icons.wifi], ["music", "Music", Icons.note]].filter(c => !Prefs.now.boardCards.includes(c[0])).map(c => ({ kind: c[0], name: c[1], icon: c[2] }))
                            x: 18; y: 18; width: parent.width - 30; spacing: 8
                            Repeater {
                                model: ScriptModel { values: chips.spare; objectProp: "kind" }
                                Chip {
                                    required property var modelData
                                    kind: modelData.kind; name: modelData.name; icon: modelData.icon
                                    // A click puts it where it usually is.
                                    onTapped: if (root.page === "bar") strip.add(kind); else if (root.page === "desktop") Tiles.add(kind, 0, 0); else Prefs.set("boardCards", [...Prefs.now.boardCards, kind])
                                }
                            }
                        }
                    }
                    Rectangle {
                        visible: root.page === "bar"
                        width: 456; height: 142; radius: Theme.r(26)
                        color: Theme.card; border { width: Theme.hair; color: Theme.line }
                        Column {
                            x: 8; y: 6; width: parent.width - 16
                            Level { wide: 300; name: "Height"; setting: "barHeight"; low: 28; high: 48; step: 2 }
                            Level { wide: 300; name: "Opacity"; setting: "barGlass"; low: 0; high: 1; step: 0.05 }
                            Line { name: "Seconds"; Flip { setting: "barSeconds" } }
                        }
                    }
                }
            }
        }
        // What is carried, under the pointer
        Loader {
            active: root.held !== ""
            x: root.at.x - width / 2
            y: root.at.y - height / 2
            sourceComponent: root.page === "bar" ? piece : tile
            Component { id: piece; ArrangePiece { kind: root.held; lifted: true } }
            Component { id: tile; Rectangle { width: name.implicitWidth + 56; height: 44; radius: Theme.r(22); color: Theme.ink; Icon { x: 16; anchors.verticalCenter: parent.verticalCenter; path: Tiles.kinds[root.held]?.icon ?? ""; size: 17; color: Theme.ground } Label { id: name; x: 41; anchors.verticalCenter: parent.verticalCenter; text: Tiles.kinds[root.held]?.name ?? ""; strong: true; color: Theme.ground } } }
        }
    }
}
