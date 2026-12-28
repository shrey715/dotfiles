pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.parts
import qs.services

// Wallpapers and presets, side by side. The chosen one is wide, the others are slices. Arrow keys or the wheel go along,
// Tab changes between the two, and Enter or a click takes it. Your own pictures can be added, and Delete puts one into the
// trash.
PanelWindow {
    id: root
    required property string monitor
    readonly property bool on: Ui.open === "walls" && Ui.screen === monitor
    property bool alive: true
    signal gone()
    onAliveChanged: if (!alive) gone()
    property bool ready: false        // so that it fades in
    Component.onCompleted: { ready = true; Walls.refresh(); at = Math.max(0, walls.indexOf(Prefs.wallpaper)); keys.forceActiveFocus(); }
    property int tab: 0
    property int at: 0
    readonly property var walls: Walls.files
    property bool sure: false         // of deleting
    onAtChanged: sure = false
    readonly property var list: tab ? Prefs.looks.map(l => ({ file: l.wallpaper ?? "", name: l.name, look: l })) : walls.map(f => ({ file: f, name: f.split("/").pop().replace(/\.\w+$/, "").replace(/[-_]+/g, " "), look: null }))
        onTabChanged: at = tab ? Math.max(0, Prefs.looks.findIndex(l => l.wallpaper === Prefs.wallpaper)) : Math.max(0, walls.indexOf(Prefs.wallpaper))
    function step(by: int): void { at = Math.max(0, Math.min(list.length - 1, at + by)); }
    function take(): void {
        const it = list[at];
        if (!it) return;
        Ui.close();
        if (it.look) Prefs.useLook(it.look); else if (it.file !== Prefs.wallpaper) Prefs.hang(it.file);
    }
    onWallsChanged: if (!tab && at >= walls.length) at = Math.max(0, walls.length - 1); else if (!tab && !had) at = Math.max(0, walls.indexOf(Prefs.wallpaper))
    readonly property bool had: walls.length > 0 && alive && at > 0
    // The window to choose files would be behind this one.
    function add(): void { Ui.close(); Walls.add(f => { Ui.toggle("walls", root.monitor); if (f) fresh = f; }); }
    property string fresh: ""
    Connections { target: Walls; function onFilesChanged(): void { if (root.fresh && root.walls.includes(root.fresh)) { root.at = root.walls.indexOf(root.fresh); root.fresh = ""; } } }
    function drop(): void {
        const it = list[at];
        if (!it || !tab && walls.length < 2) return;
        if (!sure) { sure = true; return; }
        sure = false;
        if (it.look) Prefs.dropLook(it.name); else Walls.drop(it.file);
        at = Math.max(0, Math.min(at, list.length - 1));
    }

    visible: alive
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "walls"
    WlrLayershell.keyboardFocus: on ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Item {
        anchors.fill: parent
        opacity: root.on && root.ready ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.InOutQuad; onRunningChanged: if (!running && !root.on) root.alive = false } }
        Rectangle { anchors.fill: parent; color: Theme.ground; opacity: 0.72 }
        MouseArea { anchors.fill: parent; onClicked: Ui.close(); property real run: 0; onWheel: wheel => { run += wheel.angleDelta.y || -wheel.angleDelta.x; if (Math.abs(run) >= 60) { root.step(run > 0 ? -1 : 1); run = 0; } } }
        Item {
            id: keys
            focus: true
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Left || event.key === Qt.Key_Up) root.step(-1);
                else if (event.key === Qt.Key_Right || event.key === Qt.Key_Down) root.step(1);
                else if (event.key === Qt.Key_Home) root.at = 0;
                else if (event.key === Qt.Key_End) root.at = root.list.length - 1;
                else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) root.tab = 1 - root.tab;
                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) root.take();
                else if (event.key === Qt.Key_Delete) root.drop();
                else if (event.key === Qt.Key_Escape) Ui.close();
                else if (event.text && event.text > " ") { const n = root.list.length, i = [...Array(n).keys()].map(k => (root.at + 1 + k) % n).find(k => root.list[k].name.toLowerCase().startsWith(event.text.toLowerCase())); if (i !== undefined) root.at = i; }
                else return;
                event.accepted = true;
            }
        }

        Tabs { anchors { horizontalCenter: parent.horizontalCenter; bottom: strip.top; bottomMargin: 34 } width: 300; names: ["Wallpapers", "Presets"]; current: root.tab; onPicked: index => root.tab = index }

        Item {
            id: strip
            readonly property real tall: Math.min(root.height * 0.46, 520)
            readonly property real wide: Math.min(tall * 16 / 9, root.width * 0.6)
            readonly property real thin: tall * 0.23
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: tall
            Label { anchors.centerIn: parent; visible: !root.list.length; text: root.tab ? "No presets" : "No wallpapers"; size: 16; color: Theme.soft }
            Repeater {
                model: ScriptModel { values: root.list; objectProp: root.tab ? "name" : "file" }
                Item {
                    id: card
                    required property var modelData
                    required property int index
                    readonly property int off: index - root.at
                    readonly property bool chosen: off === 0
                    readonly property bool near: Math.abs(off) < 11
                    readonly property color ground: modelData.look?.values.ground ?? "#000000"
                    width: chosen ? strip.wide : strip.thin
                    height: strip.tall
                    x: strip.width / 2 + (chosen ? -strip.wide / 2 : off < 0 ? -strip.wide / 2 + off * (strip.thin + 14) : strip.wide / 2 + 14 + (off - 1) * (strip.thin + 14))
                    visible: near
                    Behavior on x { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }
                    Behavior on width { NumberAnimation { duration: 340; easing.type: Easing.OutCubic } }

                    ClippingRectangle {
                        anchors.fill: parent
                        radius: 26
                        color: Theme.card
                        // As wide as it gets, so that it doesn't shrink and grow while it opens
                        Image {
                            anchors.centerIn: parent
                            width: strip.wide
                            height: strip.tall
                            source: card.near && card.modelData.file ? "file://" + card.modelData.file : ""
                            sourceSize: Qt.size(960, 0)
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            opacity: status === Image.Ready ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: 220 } }
                        }
                        Rectangle { anchors.fill: parent; color: "black"; opacity: card.chosen ? 0 : over.hovered ? 0.2 : 0.45; Behavior on opacity { NumberAnimation { duration: 200 } } }
                        // The colors of a preset
                        Rectangle {
                            visible: card.modelData.look !== null
                            anchors { left: parent.left; bottom: parent.bottom; margins: 14 }
                            width: 78
                            height: 34
                            radius: 17
                            color: card.ground
                            Row {
                                anchors.centerIn: parent
                                spacing: 7
                                Repeater { model: ["ground", "ink", "tint"]; Rectangle { required property string modelData; width: 14; height: 14; radius: 7; color: card.modelData.look?.values[modelData] ?? Prefs.now[modelData]; border { width: modelData === "ground" ? 1 : 0; color: Theme.soft } } }
                            }
                        }
                    }
                    Rectangle { anchors { fill: parent; margins: -5 } radius: 31; color: "transparent"; border { width: 2; color: Theme.ink } opacity: card.chosen ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 200 } } }
                    HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: if (card.chosen) root.take(); else root.at = card.index }
                }
            }
        }
        Column {
            anchors { horizontalCenter: parent.horizontalCenter; top: strip.bottom; topMargin: 30 }
            spacing: 14
            Title { anchors.horizontalCenter: parent.horizontalCenter; text: root.list[root.at]?.name ?? "" }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 8
                Pick { visible: !root.tab; text: "Add"; icon: Icons.plus; onTapped: root.add() }
                Field {
                    id: name
                    visible: root.tab === 1
                    width: 230
                    height: 32
                    hint: "Save this look as"
                    input.Keys.onEscapePressed: { text = ""; keys.forceActiveFocus(); }
                    onAccepted: { const n = text.trim(); if (!n || n === "Dots") return; Prefs.saveLook(n); text = ""; keys.forceActiveFocus(); root.at = Math.max(0, root.list.findIndex(l => l.name === n)); }
                }
                Pick { visible: root.list.length > (root.tab ? 0 : 1); text: root.sure ? "Delete?" : "Delete"; icon: Icons.close; bad: true; on: root.sure; onTapped: root.drop() }
            }
        }
    }
}
