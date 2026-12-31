pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.parts
import qs.services

// The menu of one widget, with a right click: its colors, its size, and where it goes. What you pick can be seen at once.
Item {
    id: root
    property string kind: ""
    property string monitor: ""
    property bool arranging: false
    readonly property var it: Tiles.list.find(t => t.kind === kind) ?? null
    readonly property bool on: it !== null && shown
    // The first circle of each row is what the widget has when you choose nothing.
    readonly property var bland: Object.assign({}, it ?? {}, { fill: undefined })
    readonly property color usual: Tiles.hue(Object.assign({}, it ?? {}, { tint: undefined }), Tiles.bed(it ?? {}) === "none" && !arranging)
    property bool shown: false
    property string before: ""
    anchors.fill: parent

    function open(what: string, x: real, y: real): void {
        kind = what;
        before = JSON.stringify(Prefs.now.deskTiles);
        card.x = Math.max(12, Math.min(width - card.width - 12, x));
        card.y = Math.max(Theme.bar + 8, Math.min(height - card.height - 12, y));
        card.from = Qt.point(x - card.x, y - card.y);
        shown = true;
        forceActiveFocus();
        Walls.sample();
    }
    function close(): void {
        if (!shown) return;
        shown = false;
        if (!arranging && before !== JSON.stringify(Prefs.now.deskTiles)) Flavors.offer();
    }
    onEnabledChanged: if (!enabled) shown = false
    Keys.onEscapePressed: close()
    function paint(what: var): void { Tiles.paint(kind, what); }

    MouseArea { anchors.fill: parent; enabled: root.on; acceptedButtons: Qt.AllButtons; onPressed: root.close() }

    // A row of colors to choose from: { value, color, half, none, name }
    component Colors: Column {
        id: colors
        property string title
        property string now
        property var choices: []
        property bool own: false       // any other color, from the screen
        signal chosen(value: string)
        readonly property string name: choices.find(c => c.value === now)?.name ?? now
        width: parent.width
        spacing: 8
        Item {
            width: parent.width
            height: 18
            Label { x: 4; text: colors.title; size: 13; color: Theme.soft }
            Label { anchors { right: parent.right; rightMargin: 4 } text: colors.name; size: 13; color: Theme.soft }
        }
        Flow {
            width: parent.width
            spacing: 7
            Repeater {
                model: colors.choices
                Item {
                    id: one
                    required property var modelData
                    readonly property bool on: colors.now === modelData.value
                    width: 28
                    height: 28
                    Rectangle {
                        anchors.centerIn: parent
                        width: one.on ? 20 : 28
                        height: width
                        radius: width / 2
                        color: one.modelData.color ?? "transparent"
                        border { width: 1; color: Qt.alpha(Theme.ink, 0.28) }
                        Glide on width {}
                        // Half and half goes by what is behind it, and a line through it is nothing at all.
                        Rectangle { visible: one.modelData.half ?? false; x: 1; y: 1; width: parent.width / 2 - 1; height: parent.height - 2; topLeftRadius: height / 2; bottomLeftRadius: height / 2; color: Theme.pale }
                        Rectangle { visible: one.modelData.none ?? false; anchors.centerIn: parent; width: parent.width - 6; height: 1.5; rotation: -45; color: Theme.soft }
                    }
                    Rectangle { anchors.fill: parent; radius: 14; color: "transparent"; border { width: 2; color: Theme.ink } opacity: one.on ? 1 : 0; Fade on opacity {} }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: colors.chosen(one.modelData.value) }
                }
            }
            Button { visible: colors.own; size: 28; icon.name: Icons.drop; on: colors.now.startsWith("#") && !colors.choices.some(c => c.value === colors.now); onClicked: Dropper.pick(c => colors.chosen(c)) }
        }
    }

    Rectangle {
        id: card
        width: 292
        height: inner.height + 28
        radius: Theme.r(24)
        color: Theme.ground
        border { width: Theme.hair || 1; color: Theme.hair ? Theme.line : Theme.raised }
        opacity: root.on ? 1 : 0
        visible: opacity > 0
        enabled: root.on
        // Out of the widget you clicked
        property point from
        property real size: root.on ? 1 : 0.88
        transform: Scale { origin.x: card.from.x; origin.y: card.from.y; xScale: card.size; yScale: card.size }
        Fade on opacity {}
        Glide on size { shrink: 0.14 }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

        Column {
            id: inner
            x: 14
            y: 14
            width: parent.width - 28
            spacing: 14
            Colors {
                title: "Background"
                now: root.it?.fill ?? ""
                own: true
                choices: [{ value: "", none: Tiles.bed(root.bland) === "none", color: Tiles.bed(root.bland) === "none" ? "transparent" : Tiles.base(root.bland), name: "Default" }, { value: "dark", color: Theme.deep, name: "Dark" }, { value: "light", color: Theme.pale, name: "Light" }, { value: "accent", color: root.it?.tint ?? Theme.second, name: "Accent" }, { value: "none", none: true, name: "None" }]
                onChosen: value => root.paint({ fill: value })
            }
            Colors {
                title: "Text"
                now: root.it?.ink ?? ""
                // Only what can be read on the background
                choices: [{ value: "", half: true, color: Theme.deep, name: "Automatic" }, ...[{ value: "light", color: Theme.pale, name: "Light" }, { value: "dark", color: Theme.deep, name: "Dark" }].filter(c => Tiles.legible(root.it, c.value))]
                onChosen: value => root.paint({ ink: value })
            }
            Colors {
                title: "Accent"
                now: root.it?.tint ?? ""
                own: true
                choices: [{ value: "", color: root.usual, name: "Default" }, ...(Qt.colorEqual(root.usual, Theme.second) ? [] : [{ value: String(Theme.second), color: Theme.second, name: "Theme" }]), ...["#ff7a3d", "#f5c542", "#7ed957", "#3ddbc0", "#4ea1ff", "#9d7bff", "#ff6fb1"].map(c => ({ value: c, color: c, name: c })), ...Walls.colors.filter(c => !Qt.colorEqual(c, Theme.second)).slice(0, 4).map(c => ({ value: c, color: c, name: "Wallpaper" }))]
                onChosen: value => root.paint({ tint: value })
            }
            Menu {
                width: parent.width
                onRan: root.close()
                rows: [
                    "line",
                    (Tiles.kinds[root.kind]?.sizes.length ?? 0) > 1 && { icon: Icons.corner, text: "Change size", run: () => Tiles.resize(root.kind) },
                    Object.keys(Tiles.dress(root.it ?? {})).length > 0 && { icon: Icons.again, text: "Reset colors", run: () => root.paint({ fill: "", ink: "", tint: "" }) },
                    !root.arranging && { icon: Icons.sliders, text: "Arrange widgets", run: () => Ui.arrange("desktop", root.monitor) },
                    { icon: Icons.pen, text: "Edit QML", run: () => Own.take(root.kind) },
                    root.kind in Tiles.stock && Own.text(root.kind) !== undefined && { icon: Icons.undo, text: "Use the original", run: () => Own.drop(Own.file(root.kind)) },
                    { icon: Icons.close, text: "Remove", bad: true, run: () => Tiles.drop(root.kind) }
                ]
            }
        }
    }
}
