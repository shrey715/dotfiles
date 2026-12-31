pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Widgets
import Quickshell.Wayland
import qs
import qs.parts
import qs.services

// A picture you just took, to draw on. What you draw is kept as marks, in pixels of the picture, until you copy or
// save it. Then the picture and its marks become one.
PanelWindow {
    id: root
    required property string monitor         // by name: `screen` changes when this hides
    visible: Shot.editing !== "" && Shot.screen === monitor
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: Theme.ground
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "screenshot-editor"
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    property string tool: "arrow"
    property color paint: Theme.second
    property int thick: 6                    // on the screen
    property var marks: []                   // { kind, color, thick, and points, or x y w h, or text }
    property rect cut: Qt.rect(0, 0, 1, 1)   // the part that stays
    property var past: []                    // what Undo goes back to
    property var draft: null                 // the mark being drawn
    property var typing: null                // where text is being typed
    property bool busy: false
    // Around it, for showing it to somebody: nothing, the theme, its accent, or your wallpaper
    readonly property var frames: ["", "dark", "tint", "wall"]
    property string frame: ""
    readonly property real pad: frame ? Math.round(Math.max(cut.width, cut.height) * 0.055) : 0
    readonly property real most: Math.min((width - 160) / (cut.width + 2 * pad), (height - 200) / (cut.height + 2 * pad), 1)
    readonly property real unit_: 1 / most   // pixels of the picture for one of the screen

    onVisibleChanged: if (visible) { marks = []; past = []; draft = null; typing = null; busy = false; frame = ""; cut = Qt.rect(0, 0, Shot.page.width, Shot.page.height); keys.forceActiveFocus(); }
    function add(mark: var): void { past = [...past, { marks, cut }]; marks = [...marks, mark]; }
    function undo(): void { const was = past[past.length - 1]; if (!was) return; past = past.slice(0, -1); marks = was.marks; cut = was.cut; }
    function write(): void { if (typing && word.text.trim()) add({ kind: "text", x: typing.x, y: typing.y, text: word.text, color: String(paint), size: 26 * unit_ }); typing = null; word.text = ""; keys.forceActiveFocus(); }
    function finish(how: string): void {
        if (busy) return;
        write();
        busy = true;
        // Exactly as large as the picture is, whatever size it has here.
        stage.grabToImage(shot => { shot.saveToFile(Shot.editing); Shot.done(how); }, Qt.size(Math.round(stage.width), Math.round(stage.height)));
    }

    // An arrow with a head of its own size
    function arrow(m: var): string {
        const [a, b] = [m.points[0], m.points[m.points.length - 1]], turn = Math.atan2(b.y - a.y, b.x - a.x), long = Math.min(Math.hypot(b.x - a.x, b.y - a.y) * 0.5, m.thick * 4.5);
        const side = by => `L${b.x - long * Math.cos(turn + by)} ${b.y - long * Math.sin(turn + by)}`;
        return `M${a.x} ${a.y}L${b.x} ${b.y}M${b.x} ${b.y}${side(0.52)}M${b.x} ${b.y}${side(-0.52)}`;
    }
    function line(m: var): string {
        const p = m.points;
        if (p.length < 3) return `M${p[0].x} ${p[0].y}L${p[p.length - 1].x + 0.1} ${p[p.length - 1].y}`;
        // Smooth, through the middles
        let path = `M${p[0].x} ${p[0].y}`;
        for (let i = 1; i < p.length - 1; i++) path += `Q${p[i].x} ${p[i].y} ${(p[i].x + p[i + 1].x) / 2} ${(p[i].y + p[i + 1].y) / 2}`;
        return path + `L${p[p.length - 1].x} ${p[p.length - 1].y}`;
    }

    Item {
        id: keys
        focus: true
        Keys.onPressed: event => {
            const ctrl = event.modifiers & Qt.ControlModifier, tools = ({ [Qt.Key_P]: "pen", [Qt.Key_A]: "arrow", [Qt.Key_B]: "box", [Qt.Key_M]: "marker", [Qt.Key_T]: "text", [Qt.Key_N]: "step", [Qt.Key_X]: "blocks", [Qt.Key_S]: "spot", [Qt.Key_R]: "crop" });
            if (event.key === Qt.Key_Escape) Shot.done("");
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || ctrl && event.key === Qt.Key_S) root.finish("save");
            else if (ctrl && event.key === Qt.Key_C) root.finish("copy");
            else if (ctrl && event.key === Qt.Key_Z) root.undo();
            else if (!ctrl && event.key === Qt.Key_F) root.frame = root.frames[(root.frames.indexOf(root.frame) + 1) % 4];
            else if (!ctrl && tools[event.key]) root.tool = tools[event.key];
            else return;
            event.accepted = true;
        }
    }

    component Mark: Item {
        id: mark
        required property var modelData
        readonly property var m: modelData
        readonly property bool lines: m.kind === "pen" || m.kind === "arrow"
        anchors.fill: parent
        Loader {
            active: mark.lines
            anchors.fill: parent
            sourceComponent: Shape {
                preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeWidth: mark.m.thick; strokeColor: mark.m.color; fillColor: "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin; PathSvg { path: mark.m.kind === "arrow" ? root.arrow(mark.m) : root.line(mark.m) } }
            }
        }
        Rectangle {
            visible: mark.m.kind === "box" || mark.m.kind === "marker"
            x: mark.m.x ?? 0; y: mark.m.y ?? 0; width: mark.m.w ?? 0; height: mark.m.h ?? 0
            radius: mark.m.kind === "box" ? Math.min(mark.m.thick * 1.6, width / 2, height / 2) : 0
            color: mark.m.kind === "marker" ? Qt.alpha(mark.m.color, 0.38) : "transparent"
            border { width: mark.m.kind === "box" ? mark.m.thick : 0; color: mark.m.color ?? "red" }
        }
        // Large blocks. Each has the color of one spot, so what was there can't be read any more.
        Loader {
            active: mark.m.kind === "blocks" && mark.m.w > 1 && mark.m.h > 1
            x: mark.m.x ?? 0; y: mark.m.y ?? 0; width: mark.m.w ?? 0; height: mark.m.h ?? 0
            sourceComponent: ShaderEffectSource {
                sourceItem: shown
                sourceRect: Qt.rect(mark.m.x, mark.m.y, mark.m.w, mark.m.h)
                textureSize: Qt.size(Math.max(1, Math.round(mark.m.w / mark.m.block)), Math.max(1, Math.round(mark.m.h / mark.m.block)))
                smooth: false
            }
        }
        Rectangle {
            visible: mark.m.kind === "step"
            readonly property real wide: mark.m.size ?? 0
            x: (mark.m.x ?? 0) - wide / 2; y: (mark.m.y ?? 0) - wide / 2; width: wide; height: wide; radius: wide / 2
            color: mark.m.color ?? "red"
            Label { anchors.centerIn: parent; text: mark.m.text ?? ""; size: Math.max(1, parent.wide * 0.5); strong: true; color: root.over(mark.m.color) }
        }
        Text { visible: mark.m.kind === "text"; x: mark.m.x ?? 0; y: mark.m.y ?? 0; text: mark.m.text ?? ""; textFormat: Text.PlainText; color: mark.m.color ?? "red"; font { family: Theme.font; weight: Font.DemiBold; pixelSize: Math.max(1, mark.m.size ?? 1) } }
    }
    // Black or white, whichever can be read on it
    function over(color: var): color { const c = Qt.color(color ?? "red"); return c.r * 0.3 + c.g * 0.59 + c.b * 0.11 > 0.45 ? "#000000" : "#ffffff"; }

    Item {
        id: page
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round((root.height - 96 - height) / 2)
        width: root.cut.width * root.most
        height: root.cut.height * root.most
        Item {
            id: stage
            x: -root.pad * root.most
            y: -root.pad * root.most
            width: root.cut.width + 2 * root.pad
            height: root.cut.height + 2 * root.pad
            scale: root.most
            transformOrigin: Item.TopLeft
            Rectangle {
                anchors.fill: parent
                visible: root.frame !== ""
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: root.frame === "tint" ? Theme.second : Theme.card }
                    GradientStop { position: 1; color: root.frame === "tint" ? Qt.darker(Theme.second, 2.2) : Theme.raised }
                }
            }
            Image { anchors.fill: parent; visible: root.frame === "wall"; source: visible && Paper.fitted ? "file://" + Paper.fitted : ""; fillMode: Image.PreserveAspectCrop }
            RectangularShadow { visible: root.frame !== ""; anchors.fill: sheet; radius: sheet.radius; blur: root.pad * 0.7; offset.y: root.pad * 0.12; color: "#80000000" }
        ClippingRectangle {
            id: sheet
            x: root.pad
            y: root.pad
            width: root.cut.width
            height: root.cut.height
            radius: root.pad * 0.28
            color: "transparent"
            Item {
                x: -root.cut.x
                y: -root.cut.y
                width: Shot.page.width
                height: Shot.page.height
                Image { id: shown; anchors.fill: parent; cache: false; source: root.visible ? "file://" + Shot.editing + "?" + Shot.page.width : "" }
                // Dark, except for what the light is on
                Shape {
                    id: dusk
                    readonly property var lit: [...root.marks, ...(root.draft ? [root.draft] : [])].filter(m => m.kind === "spot" && m.w > 1 && m.h > 1)
                    anchors.fill: parent
                    visible: lit.length > 0
                    ShapePath {
                        strokeWidth: -1
                        fillColor: "#a0000000"
                        fillRule: ShapePath.OddEvenFill
                        PathSvg { path: `M0 0H${Shot.page.width}V${Shot.page.height}H0Z` + dusk.lit.map(m => { const r = Math.min(12 * root.unit_, m.w / 2, m.h / 2); return `M${m.x + r} ${m.y}h${m.w - 2 * r}a${r} ${r} 0 0 1 ${r} ${r}v${m.h - 2 * r}a${r} ${r} 0 0 1 ${-r} ${r}h${2 * r - m.w}a${r} ${r} 0 0 1 ${-r} ${-r}v${2 * r - m.h}a${r} ${r} 0 0 1 ${r} ${-r}z`; }).join("") }
                    }
                }
                Repeater { model: root.marks; Mark {} }
                Repeater { model: root.draft && root.draft.kind !== "crop" ? [root.draft] : []; Mark {} }
            }
        }
        }
        // Cutting: what goes is dark
        Rectangle {
            visible: root.draft?.kind === "crop"
            x: ((root.draft?.x ?? 0) - root.cut.x) * root.most; y: ((root.draft?.y ?? 0) - root.cut.y) * root.most
            width: (root.draft?.w ?? 0) * root.most; height: (root.draft?.h ?? 0) * root.most
            color: Qt.alpha(Theme.ink, 0.12)
            border { width: 1; color: Theme.ink }
        }
        Repeater { model: 4; Rectangle { required property int index; x: (index % 2) * page.width - 5; y: Math.floor(index / 2) * page.height - 5; width: 10; height: 10; radius: 5; color: Theme.ink } }

        MouseArea {
            anchors.fill: parent
            cursorShape: root.tool === "text" ? Qt.IBeamCursor : Qt.CrossCursor
            readonly property real unit: root.unit_
            function at(mouse: var): var { return { x: Math.max(0, Math.min(root.cut.width, mouse.x * unit)) + root.cut.x, y: Math.max(0, Math.min(root.cut.height, mouse.y * unit)) + root.cut.y }; }
            property var from: null
            onPressed: mouse => {
                const p = from = at(mouse), color = String(root.paint);
                if (root.typing) root.write();
                if (root.tool === "text") { root.typing = p; word.forceActiveFocus(); return; }
                if (root.tool === "step") return root.add({ kind: "step", x: p.x, y: p.y, size: 34 * unit, color, text: String(root.marks.filter(m => m.kind === "step").length + 1) });
                if (root.tool === "pen" || root.tool === "arrow") root.draft = { kind: root.tool, color, thick: root.thick * unit, points: [p, p] };
                else root.draft = { kind: root.tool, color, thick: root.thick * unit, block: 14 * unit, x: p.x, y: p.y, w: 0, h: 0 };
            }
            onPositionChanged: mouse => {
                const d = root.draft, p = at(mouse);
                if (!d) return;
                if (d.kind === "arrow") root.draft = Object.assign({}, d, { points: [d.points[0], p] });
                else if (d.kind === "pen") { const last = d.points[d.points.length - 1]; if (Math.hypot(p.x - last.x, p.y - last.y) > 3 * unit) root.draft = Object.assign({}, d, { points: [...d.points, p] }); }
                else root.draft = Object.assign({}, d, { x: Math.min(from.x, p.x), y: Math.min(from.y, p.y), w: Math.abs(p.x - from.x), h: Math.abs(p.y - from.y) });
            }
            onReleased: {
                const d = root.draft;
                root.draft = null;
                if (!d) return;
                if (d.points ? d.kind === "arrow" && Math.hypot(d.points[1].x - d.points[0].x, d.points[1].y - d.points[0].y) < 6 * unit : d.w < 4 * unit || d.h < 4 * unit) return;
                if (d.kind !== "crop") return root.add(d);
                root.past = [...root.past, { marks: root.marks, cut: root.cut }];
                root.cut = Qt.rect(Math.round(d.x), Math.round(d.y), Math.round(d.w), Math.round(d.h));
            }
        }
        TextInput {
            id: word
            visible: root.typing !== null
            x: ((root.typing?.x ?? 0) - root.cut.x) * root.most
            y: ((root.typing?.y ?? 0) - root.cut.y) * root.most
            color: root.paint
            font { family: Theme.font; weight: Font.DemiBold; pixelSize: 26 }
            Keys.onReturnPressed: root.write()
            Keys.onEnterPressed: root.write()
            Keys.onEscapePressed: { text = ""; root.write(); }
            Rectangle { anchors { left: parent.left; right: parent.right; top: parent.bottom } height: 1; color: root.paint; opacity: 0.6; width: Math.max(20, parent.width) }
        }
    }

    Rectangle {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 30 }
        width: row.width + 24
        height: 60
        radius: Theme.r(30)
        color: Theme.card; border { width: Theme.hair; color: Theme.line }
        component Line: Item { width: 9; height: 60; Rectangle { anchors.centerIn: parent; width: 1; height: 24; color: Theme.raised } }
        Row {
            id: row
            x: 12
            height: parent.height
            spacing: 4
            Repeater {
                model: [["pen", Icons.pen, "Pen"], ["arrow", "M4.5 15.5L15 5M8 5H15V12", "Arrow"], ["box", "M3.5 5H16.5V15H3.5Z", "Box"], ["marker", "M3.5 16.5H16.5M6 13L5.5 10L12.5 3.5L15.5 6.5L9 13Z", "Marker"], ["text", "M4.5 6.5V4.5H15.5V6.5M10 4.5V15.5M8 15.5H12", "Text"], ["step", "M3.5 10A6.5 6.5 0 1 0 16.5 10A6.5 6.5 0 1 0 3.5 10M9 8L10.5 7V13", "Numbers"], ["blocks", "M3.5 3.5H16.5V16.5H3.5ZM10 3.5V16.5M3.5 10H16.5M5 5L8.5 8.5M11.5 11.5L15 15", "Pixelate"], ["spot", "M6.5 10A3.5 3.5 0 1 0 13.5 10A3.5 3.5 0 1 0 6.5 10M10 2.5V4M10 16V17.5M2.5 10H4M16 10H17.5M4.7 4.7L5.8 5.8M14.2 14.2L15.3 15.3M15.3 4.7L14.2 5.8M5.8 14.2L4.7 15.3", "Spotlight"], ["crop", "M6 2.5V14H17.5M2.5 6H14V17.5", "Crop"]]
                Rectangle {
                    id: one
                    required property var modelData
                    readonly property bool on: root.tool === modelData[0]
                    anchors.verticalCenter: parent?.verticalCenter
                    width: 40; height: 40; radius: Theme.knob(40)
                    color: on ? Theme.accent : over.hovered ? Theme.raised : "transparent"
                    Behavior on color { ColorAnimation { duration: Theme.fast } }
                    Glide on radius {}
                    Icon { anchors.centerIn: parent; path: one.modelData[1]; size: 19; color: one.on ? Theme.upon : Theme.ink }
                    HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: { root.write(); root.tool = one.modelData[0]; } }
                    Rectangle { visible: over.hovered; anchors { bottom: parent.top; bottomMargin: 18; horizontalCenter: parent.horizontalCenter } width: name.implicitWidth + 22; height: 28; radius: Theme.row(10); color: Theme.card; border { width: Theme.hair; color: Theme.line } Label { id: name; anchors.centerIn: parent; text: one.modelData[2]; size: 13 } }
                }
            }
            Line {}
            Repeater {
                model: [Theme.second, Theme.ink, "#ffd173", "#9ede8b", "#79b8ff", "#000000"]
                Rectangle {
                    id: dye
                    required property color modelData
                    anchors.verticalCenter: parent?.verticalCenter
                    width: 30; height: 30; radius: 15; color: "transparent"
                    border { width: 2; color: Qt.colorEqual(root.paint, modelData) ? Theme.ink : "transparent" }
                    Rectangle { anchors.centerIn: parent; width: 18; height: 18; radius: 9; color: dye.modelData; border { width: 1; color: Theme.raised } }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: root.paint = dye.modelData }
                }
            }
            Button { anchors.verticalCenter: parent.verticalCenter; size: 30; icon.name: Icons.drop; tone: root.paint; onClicked: Dropper.pick(c => root.paint = c) }
            Line {}
            Repeater {
                model: [3, 6, 11]
                Rectangle {
                    id: nib
                    required property int modelData
                    anchors.verticalCenter: parent?.verticalCenter
                    width: 32; height: 32; radius: 16
                    color: root.thick === modelData || wide.hovered ? Theme.raised : "transparent"
                    Rectangle { anchors.centerIn: parent; width: nib.modelData + 3; height: width; radius: width / 2; color: Theme.ink }
                    HoverHandler { id: wide; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: root.thick = nib.modelData }
                }
            }
            Line {}
            Repeater {
                model: root.frames
                Rectangle {
                    id: edge
                    required property string modelData
                    anchors.verticalCenter: parent?.verticalCenter
                    width: 34; height: 30; radius: 9; color: "transparent"
                    border { width: 2; color: root.frame === modelData ? Theme.ink : "transparent" }
                    ClippingRectangle {
                        anchors.centerIn: parent
                        width: 24; height: 20; radius: 5
                        color: ({ "": "transparent", dark: Theme.raised, tint: Theme.second, wall: Theme.raised })[edge.modelData]
                        border { width: 1; color: Theme.soft }
                        Image { anchors.fill: parent; visible: edge.modelData === "wall"; source: visible && root.visible && Paper.fitted ? "file://" + Paper.fitted : ""; sourceSize: Qt.size(48, 0); fillMode: Image.PreserveAspectCrop }
                        Rectangle { visible: edge.modelData !== ""; anchors.centerIn: parent; width: 12; height: 9; radius: 2; color: Theme.ink }
                    }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: root.frame = edge.modelData }
                }
            }
            Line {}
            Button { anchors.verticalCenter: parent.verticalCenter; size: 40; icon.name: Icons.undo; enabled: root.past.length > 0; onClicked: root.undo() }
            Item { width: 2; height: 1 }
            Pick { anchors.verticalCenter: parent.verticalCenter; height: 40; text: "Copy"; onClicked: root.finish("copy") }
            Pick { anchors.verticalCenter: parent.verticalCenter; height: 40; text: "Save"; highlighted: true; onClicked: root.finish("save") }
            Button { anchors.verticalCenter: parent.verticalCenter; size: 40; icon.name: Icons.close; onClicked: Shot.done("") }
        }
    }
}
