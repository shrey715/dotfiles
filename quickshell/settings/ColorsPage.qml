pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.parts
import qs.services

// Three colors, and whole looks to go back to.
Column {
    id: root
    spacing: 22
    property var found: []           // colors in the wallpaper
    Process {
        running: Prefs.wallpaper !== ""
        // The most colorful ones, made light enough to read on black.
        command: ["sh", "-c", `convert "$1[0]" -resize 120x120 -modulate 100,140 +dither -colors 24 -unique-colors txt:- | grep -oE '#[0-9A-Fa-f]{6}'`, "find", Prefs.wallpaper]
        stdout: StdioCollector {
            onStreamFinished: {
                const all = text.trim().split("\n").filter(Boolean).map(h => Qt.color(h)).filter(c => c.hsvSaturation > 0.35 && c.hsvValue > 0.2);
                const out = [];
                for (const c of all.sort((a, b) => b.hsvSaturation * b.hsvValue - a.hsvSaturation * a.hsvValue))
                    if (!out.some(o => Math.min(Math.abs(o.hsvHue - c.hsvHue), 1 - Math.abs(o.hsvHue - c.hsvHue)) < 0.06)) out.push(Qt.hsva(c.hsvHue, Math.min(0.78, c.hsvSaturation), 0.95, 1));
                root.found = out.slice(0, 6).map(c => String(c));
            }
        }
    }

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
                radius: on ? 22 : 14
                color: modelData
                border { width: 1; color: Theme.raised }
                scale: press.pressed ? 0.92 : 1
                Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: 90 } }
                Rectangle { anchors { fill: parent; margins: -5 } radius: 27; color: "transparent"; border { width: 2; color: Theme.ink } visible: one.on }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler { id: press; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: Prefs.set(swatches.setting, one.modelData.toLowerCase()) }
            }
        }
    }
    component Own: Line {
        id: own
        property string setting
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
        title: "Themes"
        gap: 8
        Repeater {
            model: ScriptModel { values: [{ name: "Dots", values: Prefs.pick(Prefs.lookKeys, Prefs.standard), fixed: true }, ...Prefs.looks]; objectProp: "name" }
            Rectangle {
                id: look
                required property var modelData
                width: parent.width
                height: 58
                radius: 16
                color: over.hovered ? Theme.raised : "transparent"
                Behavior on color { ColorAnimation { duration: Theme.fast } }
                Row {
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: -8
                    Repeater { model: ["ground", "ink", "tint"]; Rectangle { required property string modelData; width: 26; height: 26; radius: 13; color: look.modelData.values[modelData] ?? Prefs.standard[modelData]; border { width: 1; color: Theme.soft } } }
                }
                Label { x: 92; anchors.verticalCenter: parent.verticalCenter; text: look.modelData.name; strong: true }
                HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: Prefs.useLook(look.modelData) }
                Button { visible: !look.modelData.fixed; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } size: 30; icon: Icons.close; onTapped: Prefs.dropLook(look.modelData.name) }
            }
        }
        Row {
            width: parent.width
            spacing: 8
            Field { id: name; width: parent.width - save.width - 8; hint: "Theme name"; onAccepted: save.tapped() }
            Pick { id: save; anchors.verticalCenter: parent.verticalCenter; text: "Save theme"; on: name.text.trim() !== ""; onTapped: if (name.text.trim() && name.text.trim() !== "Dots") { Prefs.saveLook(name.text.trim()); name.text = ""; } }
        }
    }
}
