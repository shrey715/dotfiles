pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.parts
import qs.services

Column {
    id: root
    spacing: 22
    component Clock: Row {
        id: clock
        property string setting
        readonly property int minutes: { const [h, m] = Prefs.now[setting].split(":").map(Number); return h * 60 + m; }
        function step(by: int): void { const t = (minutes + by + 1440) % 1440; Prefs.set(setting, String(Math.floor(t / 60)).padStart(2, "0") + ":" + String(t % 60).padStart(2, "0")); }
        height: 46
        spacing: 10
        Button { anchors.verticalCenter: parent.verticalCenter; size: 30; icon: Icons.back; onTapped: clock.step(-30) }
        Dots { anchors.verticalCenter: parent.verticalCenter; text: Prefs.now[clock.setting]; pitch: 3; dot: 2; unlit: 0; colon: Theme.second }
        Button { anchors.verticalCenter: parent.verticalCenter; size: 30; icon: Icons.more; onTapped: clock.step(30) }
        WheelHandler { onWheel: event => clock.step(event.angleDelta.y > 0 ? 30 : -30) }
    }
    readonly property bool sun: Prefs.now.nightMode === "sun"
    Group {
        Line { name: "Night light"; Flip { setting: "nightOn" } }
        Column {
            width: parent.width
            spacing: 4
            opacity: Prefs.now.nightOn ? 1 : 0.4
            enabled: Prefs.now.nightOn
            Behavior on opacity { NumberAnimation { duration: 160 } }
            Line { name: "Schedule"; Choice { setting: "nightMode"; values: [{ text: "Sunset to sunrise", value: "sun" }, { text: "Custom", value: "times" }, { text: "Always", value: "always" }] } }
            Line { visible: Prefs.now.nightMode === "times"; name: "Start"; Clock { setting: "nightFrom" } }
            Line { visible: Prefs.now.nightMode === "times"; name: "End"; Clock { setting: "nightTo" } }
            Line { visible: root.sun && Prefs.now.place !== null; name: Prefs.now.place?.name ?? ""; Label { anchors.verticalCenter: parent.verticalCenter; text: Prefs.hours.from + " to " + Prefs.hours.to; color: Theme.soft } }
            Line { visible: root.sun && Prefs.now.place === null; name: "Location not set"; Pick { anchors.verticalCenter: parent.verticalCenter; text: "Set location"; onTapped: Prefs.visit("Weather") } }
            Line { visible: Prefs.now.nightMode !== "always"; name: "Transition"; Choice { setting: "nightFade"; values: [{ text: "None", value: 0 }, { text: "30 min", value: 30 }, { text: "1 hour", value: 60 }] } }
        }
    }
    Group {
        title: "Night temperature"
        Slider {
            width: parent.width
            icon: Icons.warm
            value: 1 - (Prefs.now.nightWarmth - 2500) / 4000
            said: Prefs.now.nightWarmth + "K"
            onMoved: value => { Prefs.set("nightWarmth", Math.round((6500 - value * 4000) / 100) * 100); Night.preview(); }
        }
    }
    Group {
        title: "Day temperature"
        Slider {
            width: parent.width
            icon: Icons.sun
            value: 1 - (Prefs.now.nightDay - 4500) / 2000
            said: Prefs.now.nightDay >= 6500 ? "Off" : Prefs.now.nightDay + "K"
            onMoved: value => Prefs.set("nightDay", Math.round((6500 - value * 2000) / 100) * 100)
        }
    }
}
