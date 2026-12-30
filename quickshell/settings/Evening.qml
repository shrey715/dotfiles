pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.parts
import qs.services

Column {
    id: root
    spacing: 34
    readonly property bool sun: Prefs.now.nightMode === "sun"
    Group {
        Line { name: "Night light"; Flip { setting: "nightOn" } }
        Column {
            width: parent.width
            spacing: 4
            opacity: Prefs.now.nightOn ? 1 : 0.4
            enabled: Prefs.now.nightOn
            Fade on opacity {}
            Line { name: "Schedule"; Choice { setting: "nightMode"; values: [{ text: "Sunset to sunrise", value: "sun" }, { text: "Custom", value: "times" }, { text: "Always", value: "always" }] } }
            Line { visible: Prefs.now.nightMode === "times"; name: "Start"; Hour { setting: "nightFrom" } }
            Line { visible: Prefs.now.nightMode === "times"; name: "End"; Hour { setting: "nightTo" } }
            Line { visible: root.sun && Prefs.now.place !== null; name: Prefs.now.place?.name ?? ""; Label { anchors.verticalCenter: parent.verticalCenter; text: Night.hours.from + " to " + Night.hours.to; color: Theme.soft } }
            Line { visible: root.sun && Prefs.now.place === null; name: "Location not set"; Pick { anchors.verticalCenter: parent.verticalCenter; text: "Set location"; onTapped: Prefs.visit("Weather") } }
            Line { visible: Prefs.now.nightMode !== "always"; name: "Transition"; Choice { setting: "nightFade"; values: [{ text: "None", value: 0 }, { text: "30 min", value: 30 }, { text: "1 hour", value: 60 }] } }
        }
    }
    Group {
        title: "Night temperature"
        idle: Prefs.now.nightOn ? "" : "Night light is off"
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
