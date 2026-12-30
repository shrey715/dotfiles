pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs
import qs.parts
import qs.services

// Battery, power mode, and keeping the laptop awake.
Column {
    id: root
    width: Theme.panel
    spacing: Theme.gap
    Component.onCompleted: { Awake.refresh(); Power.measure(); Limit.refresh(); }

    Rectangle {
        visible: Power.present
        width: parent.width
        height: Power.health ? 166 : 116
        radius: Theme.round
        color: Theme.card; border { width: Theme.hair; color: Theme.line }
        Dots { x: 18; y: 18; text: Power.percent + "%"; pitch: 6; dot: 5; unlit: 0; color: Power.low ? Theme.alert : Theme.ink }
        Column {
            anchors { right: parent.right; rightMargin: 18 }
            y: 18
            spacing: 2
            Label { anchors.right: parent.right; text: Power.words; strong: true }
            Label { anchors.right: parent.right; visible: Math.abs(Power.battery?.changeRate ?? 0) > 0.1; text: Math.abs(Power.battery?.changeRate ?? 0).toFixed(1) + " W " + (Power.plugged ? "charging" : "discharging"); size: 12; color: Theme.soft }
        }
        DotBar { x: 18; y: 78; columns: 48; rows: 3; value: Power.percent / 100; color: Power.low ? Theme.alert : Theme.ink; last: Theme.second }
        Row {
            x: 18
            y: 112
            visible: Power.health > 0
            Repeater {
                model: [{ name: "Health", value: Power.health + "%", bad: Power.health < 60 }, { name: "Capacity", value: Power.holds.toFixed(1) + " of " + Power.held.toFixed(1) + " Wh" }, { name: "Cycles", value: Power.cycles ? String(Power.cycles) : "–" }]
                Column { id: fact; required property var modelData; required property int index; width: [92, 178, 70][index]; spacing: 2; Label { text: fact.modelData.name; size: 12; color: Theme.soft } Label { text: fact.modelData.value; size: 14; strong: true; color: fact.modelData.bad ? Theme.alert : Theme.ink } }
            }
        }
    }

    BatteryLog {}
    Tabs {
        readonly property var modes: [PowerProfile.PowerSaver, PowerProfile.Balanced, ...(PowerProfiles.hasPerformanceProfile ? [PowerProfile.Performance] : [])]
        width: parent.width
        names: ["Saver", "Balanced", "Performance"].slice(0, modes.length)
        current: Math.max(0, modes.indexOf(PowerProfiles.profile))
        onPicked: index => PowerProfiles.profile = modes[index]
    }

    Entry {
        icon: Icons.eye
        name: "Keep awake"
        note: Awake.words
        open: Awake.on
        onTapped: Awake.toggle()
        side: Switch { anchors.verticalCenter: parent.verticalCenter; on: Awake.on; onToggled: Awake.toggle() }
        Column {
            width: parent.width
            spacing: 8
            Row {
                spacing: 6
                Repeater {
                    model: [{ text: "30 min", minutes: 30 }, { text: "1 hour", minutes: 60 }, { text: "3 hours", minutes: 180 }, { text: "Indefinitely", minutes: 0 }]
                    Pick { required property var modelData; text: modelData.text; on: modelData.minutes === 0 && Awake.until === 0; onTapped: Awake.start(modelData.minutes) }
                }
            }
            Pick { text: "Include lid close"; on: Awake.lid; onTapped: Awake.lid = !Awake.lid }
        }
    }
    Entry { visible: Limit.can; icon: Icons.bolt; name: "Limit charge to " + Limit.end + "%"; onTapped: Limit.toggle(); side: Switch { anchors.verticalCenter: parent.verticalCenter; on: Limit.on; onToggled: Limit.toggle() } }
    Repeater {
        model: Awake.others
        Entry { required property var modelData; icon: Icons.eye; name: modelData.who; note: modelData.why; dim: true }
    }

    Rectangle {
        width: parent.width
        height: 64
        radius: Theme.round
        color: Theme.card; border { width: Theme.hair; color: Theme.line }
        Slider { x: 12; y: 12; width: parent.width - 24; icon: Icons.sun; value: Brightness.value; onMoved: value => Brightness.set(value) }
    }
}
