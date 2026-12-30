pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.parts
import qs.services

Column {
    id: root
    spacing: 34
    readonly property var kinds: [{ key: "close", name: "Close", icon: Icons.close }, { key: "maximize", name: "Maximize", icon: Icons.maximize }, { key: "minimize", name: "Minimize", icon: Icons.minus }, { key: "menu", name: "Menu", icon: Icons.list }, { key: "above", name: "Keep above on all workspaces", icon: Icons.pin }, { key: "below", name: "Keep below", icon: Icons.below }, { key: "tile", name: "Tile", icon: Icons.grid }]
    readonly property bool lefty: Prefs.now.tbSide === "left"

    // As it will look
    Rectangle {
        width: parent.width
        height: Prefs.now.tbHeight + 70
        radius: Theme.r(18)
        color: Theme.ground
        border { width: 2; color: Theme.ink }
        Row {
            x: root.lefty ? 12 : parent.width - width - 12
            y: (Prefs.now.tbHeight - height) / 2
            spacing: 8
            layoutDirection: root.lefty ? Qt.LeftToRight : Qt.RightToLeft
            Repeater {
                model: Prefs.now.tbButtons
                Rectangle { id: dot; required property string modelData; readonly property real size: Math.max(12, Math.floor(Prefs.now.tbHeight * 0.53)); width: size; height: size; radius: size / 2; color: modelData === "close" ? Theme.second : Theme.raised; Icon { anchors.centerIn: parent; size: dot.size * 0.6; path: root.kinds.find(k => k.key === dot.modelData)?.icon ?? ""; color: dot.modelData === "close" ? Theme.ground : Theme.ink } }
            }
        }
        Label { visible: Prefs.now.tbTitle; x: Prefs.now.tbAlign === "center" ? (parent.width - width) / 2 : root.lefty ? 24 + Prefs.now.tbButtons.length * 30 : 14; height: Prefs.now.tbHeight; verticalAlignment: Text.AlignVCenter; text: "Preview"; size: Math.round(Prefs.now.tbSize * 1.25); strong: true }
        Rectangle { x: 2; y: Prefs.now.tbHeight; width: parent.width - 4; height: 1; color: Theme.card; border { width: Theme.hair; color: Theme.line } }
    }
    Group {
        Level { name: "Height"; setting: "tbHeight"; low: 24; high: 52; step: 2 }
        Line { name: "Title"; Flip { setting: "tbTitle" } }
        Level { name: "Title size"; setting: "tbSize"; low: 8; high: 16 }
        Line { name: "Title alignment"; Choice { setting: "tbAlign"; values: [{ text: "Center", value: "center" }, { text: "Left", value: "left" }] } }
        Line { name: "Button position"; Choice { setting: "tbSide"; values: [{ text: "Left", value: "left" }, { text: "Right", value: "right" }] } }
        Line { name: "Double click"; Choice { setting: "tbDouble"; values: [{ text: "Maximize", value: "maximize" }, { text: "Minimize", value: "minimize" }, { text: "Tile", value: "float" }, { text: "None", value: "none" }] } }
    }
    Group {
        title: "Buttons"
        OrderList {
            all: root.kinds
            order: [...Prefs.now.tbButtons, ...root.kinds.map(k => k.key).filter(k => !Prefs.now.tbButtons.includes(k))]
            off: root.kinds.map(k => k.key).filter(k => !Prefs.now.tbButtons.includes(k))
            onMoved: order => Prefs.set("tbButtons", order.filter(k => Prefs.now.tbButtons.includes(k)))
            onFlipped: key => Prefs.set("tbButtons", off.includes(key) ? [...Prefs.now.tbButtons, key] : Prefs.now.tbButtons.filter(k => k !== key))
        }
    }
}
