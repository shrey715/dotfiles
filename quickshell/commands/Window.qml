pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

// Your commands on the left, the one you picked on the right.
FloatingWindow {
    id: root
    title: "Commands"
    visible: Commands.shown
    implicitWidth: 940
    implicitHeight: 640
    color: Theme.ground
    onClosed: Commands.shown = false

    property string old: ""          // the name it had when it was opened; empty for a new one
    property bool quiet: false
    property string keys: ""
    property bool sure: false        // about deleting
    property bool fresh: true
    readonly property var found: {
        const words = search.text.trim().toLowerCase();
        return Commands.list.filter(c => !words || (c.name + " " + (c.about ?? "") + " " + c.run).toLowerCase().includes(words));
    }

    function open(command: var): void {
        old = command?.name ?? "";
        fresh = !command;
        name.text = command?.name ?? "";
        about.text = command?.about ?? "";
        run.text = command?.run ?? "";
        ask.text = command?.ask ?? "";
        quiet = command?.quiet ?? false;
        keys = command?.keys ?? "";
        sure = false;
        Commands.problem = "";
        if (!command) name.input.forceActiveFocus();
    }
    function save(): void { Commands.save({ name: name.text.trim(), about: about.text.trim(), run: run.text.trim(), ask: ask.text.trim(), quiet, keys }, old); }

    onVisibleChanged: if (visible) open(Commands.list[0] ?? null)
    Connections {
        target: Commands
        function onSaved(name: string): void { if (name) { root.open(Commands.find(name)); done.restart(); } else root.open(Commands.list[0] ?? null); }
    }
    Timer { id: done; interval: 1800 }
    Shortcut { sequence: "Escape"; onActivated: if (catcher.activeFocus) form.forceActiveFocus(); else Commands.shown = false }
    Shortcut { sequence: "Ctrl+S"; onActivated: root.save() }
    Shortcut { sequence: "Ctrl+N"; onActivated: root.open(null) }

    // ---- the list

    Item {
        id: side
        width: 312
        height: parent.height

        Title { x: 22; y: 22; text: "Commands"; size: 30 }
        Button { anchors { right: parent.right; rightMargin: 14 } y: 22; size: 38; icon: Icons.plus; on: root.fresh; onTapped: root.open(null) }
        Field { id: search; x: 16; y: 74; width: parent.width - 30; hint: "Search" }

        ListView {
            id: view
            x: 16
            y: 126
            width: parent.width - 30
            height: parent.height - y - 16
            clip: true
            spacing: 4
            boundsBehavior: Flickable.StopAtBounds
            model: ScriptModel { values: root.found; objectProp: "name" }
            add: Transition { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 200 } }
            remove: Transition { NumberAnimation { property: "opacity"; to: 0; duration: 140 } }
            displaced: Transition { NumberAnimation { property: "y"; duration: 240; easing.type: Easing.OutCubic } NumberAnimation { property: "opacity"; to: 1; duration: 100 } }

            delegate: Rectangle {
                id: row
                required property var modelData
                readonly property bool picked: modelData.name === root.old
                width: view.width
                height: 54
                radius: Theme.r(15)
                color: picked ? Theme.ink : hover.hovered ? Theme.raised : "transparent"
                readonly property color face: picked ? Theme.ground : Theme.ink
                Behavior on color { ColorAnimation { duration: Theme.fast } }

                Column {
                    x: 14
                    width: parent.width - 28 - (badge.visible ? badge.width + 8 : 0)
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1
                    Label { width: parent.width; text: row.modelData.name; strong: true; color: row.face }
                    Label { width: parent.width; text: row.modelData.about || row.modelData.run.replace(/\s+/g, " "); size: 12; color: Qt.alpha(row.face, 0.7) }
                }
                Label { id: badge; visible: text !== ""; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } text: (row.modelData.keys ?? "").replace(/SUPER/, "Super").replace(/SHIFT/, "⇧").replace(/CTRL/, "Ctrl").replace(/ALT/, "Alt").replace(/ \+ /g, " "); size: 11; color: Qt.alpha(row.face, 0.7) }
                HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: root.open(row.modelData) }
            }
        }
        Label { anchors.horizontalCenter: view.horizontalCenter; y: view.y + 40; visible: !root.found.length; text: Commands.list.length ? "No results" : "No commands"; color: Theme.soft }
    }

    // ---- the one you picked

    Rectangle {
        id: form
        x: side.width
        y: 16
        width: parent.width - x - 16
        height: parent.height - 32
        radius: Theme.r(28)
        color: Theme.card; border { width: Theme.hair; color: Theme.line }
        focus: true

        component Head: Label { size: 12; color: Theme.soft; leftPadding: 4 }

        Column {
            x: 24
            y: 22
            width: parent.width - 48
            spacing: 6

            Row {
                width: parent.width
                spacing: 14
                Column { width: 190; spacing: 6; Head { text: "Name" } Field { id: name; width: parent.width; onAccepted: root.save() } }
                Column { width: parent.width - 204; spacing: 6; Head { text: "Description" } Field { id: about; width: parent.width; onAccepted: root.save() } }
            }
            Item { width: 1; height: 4 }
            Head { text: "Command  $1 $@" }
            Field { id: run; code: true; width: parent.width; lines: 9; onAccepted: root.save() }
            Item { width: 1; height: 4 }

            Row {
                width: parent.width
                spacing: 14
                Column { width: 230; spacing: 6; Head { text: "Input prompt" } Field { id: ask; width: parent.width; onAccepted: root.save() } }
                Column {
                    spacing: 6
                    Head { text: "Shortcut" }
                    Rectangle {
                        width: 230
                        height: 40
                        radius: Theme.r(13)
                        color: Theme.raised
                        border { width: 1.5; color: catcher.activeFocus ? Theme.second : "transparent" }
                        Label { x: 14; anchors.verticalCenter: parent.verticalCenter; value: root.keys !== "" && !catcher.activeFocus; text: catcher.activeFocus ? "Press shortcut" : root.keys || "None"; color: root.keys && !catcher.activeFocus ? Theme.ink : Theme.soft }
                        Icon { visible: root.keys !== ""; anchors { right: parent.right; rightMargin: 13; verticalCenter: parent.verticalCenter } path: Icons.close; size: 13; color: Theme.soft; TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.keys = "" } }
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: catcher.forceActiveFocus() }
                        Item {
                            id: catcher
                            Keys.onPressed: event => {
                                event.accepted = true;
                                if ([Qt.Key_Super_L, Qt.Key_Super_R, Qt.Key_Meta, Qt.Key_Shift, Qt.Key_Control, Qt.Key_Alt, Qt.Key_AltGr].includes(event.key)) return;
                                const held = [[Qt.MetaModifier, "SUPER"], [Qt.ControlModifier, "CTRL"], [Qt.AltModifier, "ALT"], [Qt.ShiftModifier, "SHIFT"]].filter(([bit]) => event.modifiers & bit).map(([, key]) => key);
                                const named = event.key >= Qt.Key_F1 && event.key <= Qt.Key_F12 ? "F" + (event.key - Qt.Key_F1 + 1) : event.key >= 33 && event.key <= 126 ? String.fromCharCode(event.key) : "";
                                if (!named || !held.length && !named.startsWith("F")) { Commands.problem = "Requires Super, Ctrl or Alt"; return; }
                                Commands.problem = "";
                                root.keys = [...held, named].join(" + ");
                                form.forceActiveFocus();
                            }
                        }
                    }
                }
            }
            Item { width: 1; height: 4 }

            Head { text: "Run in" }
            Row {
                spacing: 8
                Repeater {
                    model: [{ text: "Terminal", quiet: false }, { text: "Background", quiet: true }]
                    Rectangle {
                        id: way
                        required property var modelData
                        readonly property bool on: root.quiet === modelData.quiet
                        width: label.implicitWidth + 32
                        height: 38
                        radius: Theme.r(on ? 19 : 13)
                        color: on ? Theme.accent : over.hovered ? Qt.lighter(Theme.raised, 1.35) : Theme.raised
                        Behavior on color { ColorAnimation { duration: Theme.fast } }
                        Behavior on radius { NumberAnimation { duration: 200 } }
                        Label { id: label; anchors.centerIn: parent; text: way.modelData.text; size: 13; strong: true; color: way.on ? Theme.ground : Theme.ink }
                        HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: root.quiet = way.modelData.quiet }
                    }
                }
            }
        }

        Label { x: 28; anchors { bottom: parent.bottom; bottomMargin: 74 } width: parent.width - 56; text: Commands.problem; size: 13; color: Theme.alert }

        component Do: Rectangle {
            id: does
            property string text
            property bool main: false
            property bool bad: false
            signal tapped
            width: said.implicitWidth + 36
            height: 40
            radius: Theme.r(20)
            color: bad ? Theme.alert : main ? Theme.ink : on.hovered ? Qt.lighter(Theme.raised, 1.35) : Theme.raised
            Behavior on color { ColorAnimation { duration: Theme.fast } }
            Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            Label { id: said; anchors.centerIn: parent; text: does.text; strong: true; color: does.bad || does.main ? Theme.ground : Theme.ink }
            HoverHandler { id: on; cursorShape: Qt.PointingHandCursor }
            TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: does.tapped() }
        }
        Row {
            anchors { right: parent.right; rightMargin: 24; bottom: parent.bottom; bottomMargin: 22 }
            spacing: 8
            Do { visible: !root.fresh; text: "Run"; onTapped: Commands.run(root.old, "") }
            Do { text: done.running ? "Saved" : "Save"; main: true; onTapped: root.save() }
        }
        Do {
            x: 24
            anchors { bottom: parent.bottom; bottomMargin: 22 }
            visible: !root.fresh
            text: root.sure ? "Delete " + root.old + "?" : "Delete"
            bad: root.sure
            onTapped: { if (root.sure) Commands.remove(root.old); else { root.sure = true; unsure.restart(); } }
            Timer { id: unsure; interval: 2800; onTriggered: root.sure = false }
        }
    }
}
