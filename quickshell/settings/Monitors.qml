pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs
import qs.parts
import qs.services

Column {
    id: root
    spacing: 22
    readonly property var it: Screens.one
    readonly property var sizes: [...new Set((it?.modes ?? []).map(m => m.split("@")[0]))]
    readonly property var rates: (it?.modes ?? []).filter(m => m.split("@")[0] === it.mode.split("@")[0]).map(m => m.split("@")[1])
    function mode(text: string): void { const [w, h] = text.split("@")[0].split("x").map(Number); Screens.change(it.name, { mode: text, width: w, height: h }); }
    Process {
        id: profile
        command: ["zenity", "--file-selection", "--title=Color profile", "--filename=/usr/share/color/icc/colord/", "--file-filter=Profiles | *.icc *.icm"]
        stdout: StdioCollector { onStreamFinished: if (text.trim()) Screens.change(root.it.name, { icc: text.trim() }) }
    }
    Component.onCompleted: { Screens.reset(); Screens.refresh(); }

    Group {
        Rectangle {
            id: table
            width: parent.width
            height: 250
            radius: Theme.r(16)
            color: "#0a0a0a"
            readonly property var live: Screens.draft.filter(s => s.on && !s.mirror)
            readonly property real x1: Math.max(1, ...live.map(s => s.x + Screens.wide(s)))
            readonly property real y1: Math.max(1, ...live.map(s => s.y + Screens.tall(s)))
            readonly property real k: Math.min((width - 60) / x1, (height - 50) / y1, 0.11)
            Repeater {
                model: table.live.map(s => s.name)
                Rectangle {
                    id: screen
                    required property string modelData
                    readonly property var s: Screens.draft.find(d => d.name === modelData) ?? null
                    readonly property bool on: Screens.one?.name === modelData
                    property real dx: 0
                    property real dy: 0
                    x: (table.width - table.x1 * table.k) / 2 + (s?.x ?? 0) * table.k + dx
                    y: (table.height - table.y1 * table.k) / 2 + (s?.y ?? 0) * table.k + dy
                    width: s ? Screens.wide(s) * table.k - 4 : 0
                    height: s ? Screens.tall(s) * table.k - 4 : 0
                    z: drag.active ? 2 : 1
                    radius: Theme.r(14)
                    color: on ? Theme.accent : Theme.raised
                    Behavior on color { ColorAnimation { duration: Theme.fast } }
                    Behavior on x { enabled: !drag.active; NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                    Behavior on y { enabled: !drag.active; NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                    Column {
                        anchors.centerIn: parent
                        width: parent.width - 16
                        Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: screen.s?.title ?? ""; strong: true; size: 13; color: screen.on ? Theme.ground : Theme.ink }
                        Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: screen.s ? screen.s.width + " × " + screen.s.height : ""; size: 11; color: Qt.alpha(screen.on ? Theme.ground : Theme.ink, 0.65) }
                    }
                    HoverHandler { cursorShape: table.live.length > 1 ? Qt.OpenHandCursor : Qt.PointingHandCursor }
                    TapHandler { onTapped: Screens.picked = screen.modelData }
                    DragHandler {
                        id: drag
                        target: null
                        enabled: table.live.length > 1
                        onTranslationChanged: if (active) { screen.dx = translation.x; screen.dy = translation.y; }
                        onActiveChanged: {
                            if (active) { Screens.picked = screen.modelData; return; }
                            const to = { x: screen.s.x + screen.dx / table.k, y: screen.s.y + screen.dy / table.k };
                            screen.dx = 0; screen.dy = 0;
                            Screens.change(screen.modelData, to);
                        }
                    }
                }
            }
            Row {
                anchors { right: parent.right; bottom: parent.bottom; margins: 12 }
                z: 3
                visible: Screens.changed || Screens.left > 0
                spacing: 8
                Pick { visible: !Screens.left; text: "Apply"; on: true; onTapped: Screens.attempt() }
                Pick { visible: !Screens.left; text: "Cancel"; onTapped: Screens.reset() }
                Pick { visible: Screens.left > 0; text: "Keep"; on: true; onTapped: Screens.keep() }
                Pick { visible: Screens.left > 0; text: "Revert  " + Screens.left; onTapped: Screens.revert() }
            }
        }
        Item { width: 1; height: 4 }
        Row {
            visible: Screens.draft.length > 1
            spacing: 6
            Pick { text: "Extend"; on: Screens.way === "both"; onTapped: Screens.arrange("both") }
            Pick { text: "Mirror"; on: Screens.way === "same"; onTapped: Screens.arrange("same") }
            Repeater { model: Screens.draft.map(s => s.name); Pick { required property string modelData; text: "Only " + (Screens.draft.find(s => s.name === modelData)?.title ?? "").replace("Laptop", "laptop"); on: Screens.way === modelData; onTapped: Screens.arrange(modelData) } }
        }
    }

    Group {
        visible: root.it !== null
        title: root.it?.title ?? ""
        Line { visible: Screens.draft.length > 1; name: "Enabled"; Switch { anchors.verticalCenter: parent.verticalCenter; on: root.it?.on ?? false; onToggled: Screens.change(root.it.name, { on: !on, mirror: "" }) } }
        component Many: Item {
            id: many
            property string name
            default property alias picks: flow.data
            width: parent.width
            height: Math.max(46, flow.height + 14)
            Label { x: 10; y: 14; text: many.name }
            Flow { id: flow; anchors { right: parent.right; rightMargin: 6 } y: 7; width: parent.width - 170; spacing: 6; layoutDirection: Qt.RightToLeft }
        }
        Many { name: "Resolution"; Repeater { model: root.sizes.slice(0, 10).reverse(); Pick { required property string modelData; text: modelData.replace("x", " × "); on: root.it?.mode.split("@")[0] === modelData; onTapped: root.mode(root.it.modes.find(m => m.startsWith(modelData + "@"))) } } }
        Many { name: "Refresh rate"; Repeater { model: [...root.rates].slice(0, 8).reverse(); Pick { required property string modelData; text: Math.round(Number(modelData)) + " Hz"; on: Math.abs(Number(root.it?.mode.split("@")[1]) - Number(modelData)) < 0.02; onTapped: root.mode(root.it.mode.split("@")[0] + "@" + modelData) } } }
        Many { name: "Scale"; Repeater { model: [2, 1.6, 1.333333, 1.25, 1]; Pick { required property real modelData; text: Math.round(modelData * 100) + "%"; on: Math.abs((root.it?.scale ?? 1) - modelData) < 0.01; onTapped: Screens.change(root.it.name, { scale: modelData }) } } }
        Many { name: "Colors"; Repeater { model: [{ t: "Wide", v: "wide" }, { t: "DCI-P3", v: "dcip3" }, { t: "EDID", v: "edid" }, { t: "sRGB", v: "srgb" }, { t: "Automatic", v: "auto" }]; Pick { required property var modelData; text: modelData.t; on: !root.it?.icc && root.it?.cm === modelData.v; onTapped: Screens.change(root.it.name, { cm: modelData.v, icc: "" }) } } }
        Line {
            name: "Color profile"
            Label { anchors.verticalCenter: parent.verticalCenter; visible: !!root.it?.icc; text: (root.it?.icc ?? "").split("/").pop(); size: 13; color: Theme.soft }
            Button { visible: !!root.it?.icc; anchors.verticalCenter: parent.verticalCenter; size: 30; icon: Icons.close; onTapped: Screens.change(root.it.name, { icc: "" }) }
            Pick { anchors.verticalCenter: parent.verticalCenter; text: "Browse"; onTapped: profile.running = true }
        }
        Line { name: "HDR"; Switch { anchors.verticalCenter: parent.verticalCenter; on: root.it?.cm === "hdr"; onToggled: Screens.change(root.it.name, on ? { cm: "auto" } : { cm: "hdr", deep: true, icc: "" }) } }
        Line { name: "10-bit color"; Switch { anchors.verticalCenter: parent.verticalCenter; on: root.it?.deep ?? false; onToggled: Screens.change(root.it.name, { deep: !on }) } }
        Many { name: "Adaptive sync"; Repeater { model: [{ t: "Full screen only", v: 2 }, { t: "Always", v: 1 }, { t: "Off", v: 0 }]; Pick { required property var modelData; text: modelData.t; on: root.it?.vrr === modelData.v; onTapped: Screens.change(root.it.name, { vrr: modelData.v }) } } }
        Many { name: "Rotation"; Repeater { model: [{ t: "Right", v: 3 }, { t: "Upside down", v: 2 }, { t: "Left", v: 1 }, { t: "None", v: 0 }]; Pick { required property var modelData; text: modelData.t; on: root.it?.turn === modelData.v; onTapped: Screens.change(root.it.name, { turn: modelData.v }) } } }
    }
}
