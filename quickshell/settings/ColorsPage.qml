pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.parts
import qs.services

// Three colors, and what the interface is made of.
Column {
    id: root
    spacing: 34
    readonly property var found: Walls.colors
    Component.onCompleted: Walls.sample()

    component Swatches: Flow {
        id: swatches
        property string setting
        property var values: []
        width: parent.width - 20
        x: 0
        spacing: 10
        Repeater {
            model: swatches.values
            Rectangle {
                Press { id: press; text: one.modelData; onClicked: Prefs.change({ [swatches.setting]: one.modelData.toLowerCase(), palette: "" }) }
                id: one
                required property string modelData
                readonly property bool on: Prefs.now[swatches.setting].toLowerCase() === modelData.toLowerCase()
                width: 44
                height: 44
                radius: Theme.knob(44)
                color: modelData
                border { width: 1; color: Theme.raised }
                scale: press.pressed ? 0.92 : 1
                Glide on radius {}
                Glide on scale { time: 0.14 }
                Rectangle { anchors { fill: parent; margins: -5 } radius: Theme.knob(54); color: "transparent"; border { width: 2; color: Theme.ink } visible: one.on }
            }
        }
    }
    component Custom: Line {
        id: own
        Button { anchors.verticalCenter: parent.verticalCenter; size: 32; icon.name: Icons.drop; onClicked: Dropper.pick(c => Prefs.change({ [own.setting]: c, palette: "" })) }
        Field {
            code: true
            id: field
            anchors.verticalCenter: parent.verticalCenter
            width: 130
            text: Prefs.now[own.setting]
            onTextChanged: if (field.activeFocus && /^#[0-9a-f]{6}$/i.test(text)) Prefs.change({ [own.setting]: text.toLowerCase(), palette: "" })
            Connections { target: Prefs; function onNowChanged(): void { if (!field.activeFocus) field.text = Prefs.now[own.setting]; } }
        }
    }

    Group {
        title: "From wallpaper"
        gap: 12
        Grid {
            id: sets
            width: parent.width
            columns: 4
            spacing: 10
            Repeater {
                model: Tones.styles
                Rectangle {
                    Press { id: press; text: one.modelData.name ?? ""; onClicked: Prefs.change(Object.assign({ palette: one.modelData.id }, one.tones)) }
                    id: one
                    required property var modelData
                    readonly property var tones: Tones.set(modelData.id, root.found)
                    readonly property bool on: Prefs.now.palette === modelData.id && ["ground", "ink", "tint"].every(k => Prefs.now[k] === tones[k])
                    width: (sets.width - 30) / 4
                    height: 84
                    radius: Theme.r(18)
                    color: tones.ground
                    border { width: 1; color: Theme.raised }
                    Behavior on color { ColorAnimation { duration: Theme.t(260) } }
                    Rectangle { anchors { fill: parent; margins: -4 } radius: Theme.r(22); color: "transparent"; border { width: 2; color: Theme.second } opacity: one.on ? 1 : 0; Fade on opacity {} }
                    Label { x: 14; y: 13; width: parent.width - 28; text: one.modelData.name; strong: true; color: one.tones.ink }
                    Row {
                        x: 14
                        anchors { bottom: parent.bottom; bottomMargin: 14 }
                        spacing: 6
                        Rectangle { width: 34; height: 16; radius: 8; color: one.tones.tint }
                        Rectangle { width: 16; height: 16; radius: 8; color: one.tones.ink }
                        Rectangle { width: 16; height: 16; radius: 8; color: Qt.alpha(one.tones.ink, 0.25) }
                    }
                    scale: press.pressed ? 0.97 : 1
                    Glide on scale { time: 0.14 }
                }
            }
        }
        Line { name: "Follow wallpaper"; note: Prefs.now.palette ? "All colors change with it" : "The accent changes with it"; Flip { setting: "tintFollows" } }
    }
    Group {
        title: "Accent"
        gap: 14
        Item { width: 1; height: 1 }
        Swatches { setting: "tint"; values: ["#f2383c", "#ff7a3d", "#f5c542", "#7ed957", "#3ddbc0", "#4ea1ff", "#9d7bff", "#ff6fb1", "#f4f4f2"] }
        Label { visible: root.found.length > 0; x: 0; text: "From wallpaper"; size: 12; color: Theme.soft }
        Swatches { visible: root.found.length > 0; setting: "tint"; values: root.found }
        Line { name: "Pick from wallpaper"; Button { anchors.verticalCenter: parent.verticalCenter; size: 32; icon.name: Icons.picture; onClicked: Dropper.wall(c => Prefs.change({ tint: c, palette: "" })) } }
        Custom { name: "Custom"; setting: "tint"; note: Prefs.now.tintFollows ? "Changes with the wallpaper" : "" }
    }
    Group {
        title: "Background"
        gap: 14
        Item { width: 1; height: 1 }
        Swatches { setting: "ground"; values: ["#000000", "#0b0b0c", "#121212", "#0a0d14", "#0c1210", "#140d0c", "#120d16"] }
        Custom { name: "Custom"; setting: "ground" }
    }
    Group {
        title: "Text"
        gap: 14
        Item { width: 1; height: 1 }
        Swatches { setting: "ink"; values: ["#f4f4f2", "#ffffff", "#d9d9d6", "#f3e9d8", "#dfe7f2"] }
        Custom { name: "Custom"; setting: "ink" }
        Line { visible: Tones.contrast(Prefs.now.ink, Prefs.now.ground) < 60; name: "Hard to read on this background"; Pick { anchors.verticalCenter: parent.verticalCenter; text: "Increase contrast"; highlighted: true; onClicked: Prefs.set("ink", String(Tones.readable(Prefs.now.ink, Prefs.now.ground, 75))) } }
    }

    Group {
        title: "Style"
        Level { name: "Outline"; setting: "hair"; low: 0; high: 2; step: 0.25 }
        Level { name: "Surface contrast"; setting: "depth"; low: 0; high: 2; step: 0.1 }
        Line {
            id: edge
            visible: Prefs.now.hair > 0
            name: "Outline color"
            setting: "lineTone"
            readonly property bool own: Prefs.now.lineTone.startsWith("#")
            Pick { anchors.verticalCenter: parent.verticalCenter; text: "Text"; on: Prefs.now.lineTone === ""; onClicked: Prefs.set("lineTone", "") }
            Pick { anchors.verticalCenter: parent.verticalCenter; text: "Accent"; on: Prefs.now.lineTone === "accent"; onClicked: Prefs.set("lineTone", "accent") }
            Pick { anchors.verticalCenter: parent.verticalCenter; text: "Custom"; on: edge.own; onClicked: if (!edge.own) Prefs.set("lineTone", Tones.outline(Prefs.now)) }
        }
        Custom { visible: Prefs.now.hair > 0 && edge.own; name: "Custom outline"; setting: "lineTone" }
        Line { name: "Fill with accent"; Flip { setting: "fillOn" } }
        Label { text: "Numbers"; topPadding: 8 }
        Samples { values: [["Dots", "dots", dotted], ["Thin", "thin", thin]].map(v => ({ text: v[0], draw: v[2], on: Prefs.now.digits === v[1], run: () => Prefs.set("digits", v[1]) })) }
        Component { id: dotted; Dots { text: "10:42"; pitch: 3; dot: 2.4; unlit: 0; dotted: true } }
        Component { id: thin; Text { text: "10:42"; color: Theme.ink; font { family: Theme.font; pixelSize: 32; weight: Font.ExtraLight } } }
        Label { text: "Titles" }
        Samples { values: [["Plain", "plain", plainly], ["Dots", "dots", dotTitle]].map(v => ({ text: v[0], draw: v[2], on: Prefs.now.titles === v[1], run: () => Prefs.set("titles", v[1]) })) }
        Component { id: plainly; Label { text: "Colors"; size: 22; strong: true } }
        Component { id: dotTitle; Text { text: "COLORS"; color: Theme.ink; renderType: Text.CurveRendering; font { family: Theme.dots; pixelSize: 20 } } }
        Label { text: "App icons" }
        Samples { values: [["Color", "color"], ["One color", "mono"], ["Dots", "dots"]].map((v, i) => ({ text: v[0], draw: [colored, single, dottedIcons][i], on: Prefs.now.iconStyle === v[1], run: () => Prefs.set("iconStyle", v[1]) })) }
        component Trio: Row { id: trio; property string style; spacing: 8; Repeater { model: ["firefox", "spotify-client", "kitty"]; Image { required property string modelData; width: 34; height: 34; sourceSize: Qt.size(68, 68); source: trio.style === "dots" ? Quickshell.iconPath(modelData, true) : "file://" + Apps.own + trio.style + "/" + modelData + ".png" } } }
        Component { id: colored; Trio { style: "color" } }
        Component { id: single; Trio { style: "mono" } }
        Component { id: dottedIcons; Trio { style: "dots" } }
        Line { name: "Wallpaper overlay"; Choice { setting: "marks"; values: [{ text: "None", value: "none" }, { text: "Marks", value: "survey" }, { text: "Grid", value: "grid" }, { text: "Halftone", value: "print" }, ...Own.overlays.map(n => ({ text: n, value: "my/" + n }))] } }
    }
    // Whether other programs go along. What theme/apply overwrites in their files was put aside before the first time.
    Group {
        title: "Colors of apps"
        Line { visible: Lamps.able; name: "RGB lights"; note: "In the accent color, through OpenRGB"; Flip { setting: "rgb" } }
        Repeater {
            model: [{ id: "gtk", name: "GTK apps" }, { id: "kde", name: "KDE apps", own: true }, { id: "kitty", name: "Terminal" }, { id: "kcalc", name: "Calculator" }]
            Line {
                id: app
                required property var modelData
                name: modelData.name
                Repeater {
                    model: [{ text: "Follow", value: "" }, { text: "Black and white", value: "plain" }, ...(app.modelData.own ? [{ text: "Untouched", value: "own" }] : [])]
                    Pick { required property var modelData; anchors.verticalCenter: parent?.verticalCenter; text: modelData.text; on: (Prefs.now.appLooks[app.modelData.id] ?? "") === modelData.value; onClicked: { const next = Object.assign({}, Prefs.now.appLooks); if (modelData.value) next[app.modelData.id] = modelData.value; else delete next[app.modelData.id]; Prefs.set("appLooks", next); } }
                }
            }
        }
    }
}
