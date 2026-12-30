import QtQuick
import qs
import qs.parts
import qs.services

Column {
    spacing: 34
    Group {
        Line { name: "Pieces"; Pick { anchors.verticalCenter: parent.verticalCenter; text: "Arrange"; icon: Icons.sliders; onTapped: { Prefs.shown = false; Ui.arrange("bar", ""); } } }
        Level { name: "Height"; setting: "barHeight"; low: 28; high: 48; step: 2 }
        Level { name: "Opacity"; setting: "barGlass"; low: 0; high: 1; step: 0.05 }
    }
    Group {
        title: "Auto-hide"
        component Way: Choice { values: [{ text: "Never", value: "never" }, { text: "Empty desktop", value: "bare" }, { text: "Open windows", value: "room" }, { text: "Always", value: "always" }] }
        Line { name: "Tiled workspaces"; Way { setting: "barAway" } }
        Line { name: "Floating workspaces"; Way { setting: "barAwayFree" } }
        Level { name: "Delay"; idle: Prefs.now.barAway === "never" && Prefs.now.barAwayFree === "never"; note: idle ? "Auto-hide is off" : ""; setting: "barStay"; low: 0.1; high: 3; step: 0.1; unit: " s" }
    }
    Group {
        title: "Lights"
        Line { name: "Calls and alarms"; Flip { setting: "glowCall" } }
        Line { name: "Charging"; Flip { setting: "glowCharge" } }
        Line { name: "Timers"; Flip { setting: "glowTimer" } }
        Line { name: "Every notification"; Flip { setting: "glowNotice" } }
    }
    Group {
        title: "Privacy"
        Line { name: "Camera"; Flip { setting: "dotCamera" } }
        Line { name: "Microphone"; Flip { setting: "dotMic" } }
        Line { name: "Screen sharing"; Flip { setting: "dotScreen" } }
        Line { name: "Location"; Flip { setting: "dotPlace" } }
    }
    Group {
        title: "Clock"
        Line { name: "Date"; Choice { setting: "barDate"; values: [{ text: "None", value: "" }, { text: Qt.formatDate(new Date(), "ddd d"), value: "ddd d" }, { text: Qt.formatDate(new Date(), "d MMM"), value: "d MMM" }, { text: Qt.formatDate(new Date(), "ddd d MMM"), value: "ddd d MMM" }] } }
        Line { name: "Seconds"; Flip { setting: "barSeconds" } }
        Line { name: "24-hour clock"; Flip { setting: "clock24" } }
    }
}
