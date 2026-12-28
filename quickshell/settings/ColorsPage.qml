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
    spacing: 22
    readonly property var found: Walls.colors
    Component.onCompleted: Walls.sample()

    component Swatches: Flow {
        id: swatches
        property string setting
        property var values: []
        width: parent.width - 20
        x: 10
        spacing: 10
        Repeater {
            model: swatches.values
            Rectangle {
                id: one
                required property string modelData
                readonly property bool on: Prefs.now[swatches.setting].toLowerCase() === modelData.toLowerCase()
                width: 44
                height: 44
                radius: Theme.r(on ? 22 : 14)
                color: modelData
                border { width: 1; color: Theme.raised }
                scale: press.pressed ? 0.92 : 1
                Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: 90 } }
                Rectangle { anchors { fill: parent; margins: -5 } radius: Theme.r(27); color: "transparent"; border { width: 2; color: Theme.ink } visible: one.on }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler { id: press; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: Prefs.set(swatches.setting, one.modelData.toLowerCase()) }
            }
        }
    }
    component Own: Line {
        id: own
        property string setting
        Button { anchors.verticalCenter: parent.verticalCenter; size: 32; icon: Icons.drop; onTapped: Dropper.pick(c => Prefs.set(own.setting, c)) }
        Field {
            code: true
            id: field
            anchors.verticalCenter: parent.verticalCenter
            width: 130
            text: Prefs.now[own.setting]
            input.onTextChanged: if (/^#[0-9a-f]{6}$/i.test(text)) Prefs.set(own.setting, text.toLowerCase())
            Connections { target: Prefs; function onNowChanged(): void { if (!field.input.activeFocus) field.text = Prefs.now[own.setting]; } }
        }
    }

    Group {
        title: "Accent"
        gap: 14
        Item { width: 1; height: 1 }
        Swatches { setting: "tint"; values: ["#f2383c", "#ff7a3d", "#f5c542", "#7ed957", "#3ddbc0", "#4ea1ff", "#9d7bff", "#ff6fb1", "#f4f4f2"] }
        Label { visible: root.found.length > 0; x: 10; text: "From wallpaper"; size: 12; color: Theme.soft }
        Swatches { visible: root.found.length > 0; setting: "tint"; values: root.found }
        Line { name: "Pick from wallpaper"; Button { anchors.verticalCenter: parent.verticalCenter; size: 32; icon: Icons.picture; onTapped: Dropper.wall(c => Prefs.set("tint", c)) } }
        Line { name: "Follow wallpaper"; Flip { setting: "tintFollows" } }
        Own { name: "Custom"; setting: "tint" }
    }
    Group {
        title: "Background"
        gap: 14
        Item { width: 1; height: 1 }
        Swatches { setting: "ground"; values: ["#000000", "#0b0b0c", "#121212", "#0a0d14", "#0c1210", "#140d0c", "#120d16"] }
        Own { name: "Custom"; setting: "ground" }
    }
    Group {
        title: "Text"
        gap: 14
        Item { width: 1; height: 1 }
        Swatches { setting: "ink"; values: ["#f4f4f2", "#ffffff", "#d9d9d6", "#f3e9d8", "#dfe7f2"] }
        Own { name: "Custom"; setting: "ink" }
    }

    Group {
        title: "Style"
        Level { name: "Roundness"; setting: "round"; low: 0; high: 1.4; step: 0.05 }
        Level { name: "Outline"; setting: "hair"; low: 0; high: 2; step: 0.25 }
        Own { visible: Prefs.now.hair > 0; name: "Outline color"; setting: "lineTone" }
        Line { name: "Fill with accent"; Flip { setting: "fillOn" } }
        Line { name: "Numbers"; Choice { setting: "digits"; values: [{ text: "Dots", value: "dots" }, { text: "Thin", value: "thin" }] } }
        Line { name: "Wallpaper overlay"; Choice { setting: "marks"; values: [{ text: "None", value: "none" }, { text: "Marks", value: "survey" }, { text: "Grid", value: "grid" }, { text: "Halftone", value: "print" }] } }
    }
    Group {
        title: "Presets"
        Line { name: Flavors.active ? Flavors.active + (Flavors.edited ? ", edited" : "") : "Custom"; Pick { visible: Flavors.edited; anchors.verticalCenter: parent.verticalCenter; text: "Save changes"; on: true; onTapped: Flavors.save() } Pick { anchors.verticalCenter: parent.verticalCenter; text: "Browse"; icon: Icons.picture; onTapped: { Prefs.shown = false; Ui.browse(1); } } }
        Line { name: "Presets that came with the desktop"; Pick { anchors.verticalCenter: parent.verticalCenter; text: "Restore"; icon: Icons.again; onTapped: Flavors.restore() } }
    }
}
