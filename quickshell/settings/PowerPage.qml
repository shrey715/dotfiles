import QtQuick
import Quickshell.Services.UPower
import qs
import qs.parts
import qs.services

Column {
    id: root
    spacing: 34
    Component.onCompleted: { Limit.refresh(); Awake.refresh(); }
    readonly property bool split: Prefs.now.powerSplit
    readonly property var modes: [{ text: "Unchanged", value: "" }, { text: "Saver", value: "saver" }, { text: "Balanced", value: "balanced" }, ...(PowerProfiles.hasPerformanceProfile ? [{ text: "Performance", value: "performance" }] : [])]
    Group {
        title: root.split ? "Idle, on battery" : "Idle"
        Line { name: "Keyboard light off"; visible: Brightness.keys >= 0; Choice { setting: "idleKeys"; values: [{ text: "15 s", value: 0.25 }, { text: "30 s", value: 0.5 }, { text: "1 min", value: 1 }, { text: "5 min", value: 5 }, { text: "Never", value: 0 }] } }
        Minutes { name: "Dim screen"; setting: "idleDim" }
        Minutes { name: "Lock"; setting: "idleLock" }
        Minutes { name: "Turn off screen"; setting: "idleOff" }
        Minutes { name: root.split ? "Sleep" : "Sleep, on battery"; setting: "idleSleep" }
        Line { name: "Separate settings when plugged in"; Flip { setting: "powerSplit" } }
    }
    Group {
        visible: root.split
        title: "Idle, plugged in"
        Minutes { name: "Dim screen"; setting: "acDim" }
        Minutes { name: "Lock"; setting: "acLock" }
        Minutes { name: "Turn off screen"; setting: "acOff" }
        Minutes { name: "Sleep"; setting: "acSleep" }
    }
    // Apps that hold sleep or the lock back right now
    Group {
        title: "Keeping the computer awake"
        visible: Awake.others.length > 0 || Awake.on
        Timer { interval: 5000; repeat: true; running: root.visible; onTriggered: Awake.refresh() }
        Line { visible: Awake.on; name: "Keep awake"; note: Awake.words; Pick { anchors.verticalCenter: parent.verticalCenter; text: "Turn off"; onClicked: Awake.stop() } }
        Repeater { model: Awake.others; Line { required property var modelData; name: modelData.who; note: modelData.why } }
    }
    Group {
        title: "Buttons"
        Line { name: "Lid close"; Choice { setting: "lid"; values: [{ text: "Sleep", value: "sleep" }, { text: "Lock", value: "lock" }, { text: "Screen off", value: "screen" }, { text: "Do nothing", value: "none" }] } }
        Line { name: "Power button"; Choice { setting: "powerKey"; values: [{ text: "Power off", value: "off" }, { text: "Ask", value: "ask" }, { text: "Sleep", value: "sleep" }, { text: "Lock", value: "lock" }, { text: "Do nothing", value: "none" }] } }
        Line { name: "Pause media on sleep"; Flip { setting: "pauseMusic" } }
    }
    Group {
        title: "Games"
        Line { name: "Automatic game mode"; Flip { setting: "gameAuto" } }
    }
    Group {
        title: "Battery"
        visible: Power.present
        Line { name: "Power mode on battery"; Choice { setting: "onBattery"; values: root.modes } }
        Line { name: "Power mode when plugged in"; Choice { setting: "onPower"; values: root.modes } }
        Line { name: "Fewer effects in power saver"; Flip { setting: "saveEffects" } }
        Line { name: "Low battery warning"; Choice { setting: "lowWarn"; values: [10, 15, 20, 30].map(v => ({ text: v + "%", value: v })) } }
        Line { name: "Critical level"; Choice { setting: "lowAt"; values: [3, 5, 8, 10].map(v => ({ text: v + "%", value: v })) } }
        Line { name: "At critical level"; Choice { setting: "lowDo"; values: [{ text: "Do nothing", value: "none" }, { text: "Sleep", value: "sleep" }, { text: "Power off", value: "off" }] } }
        Line { visible: Limit.can; name: "Limit charge to " + Limit.end + "%"; Switch { anchors.verticalCenter: parent.verticalCenter; on: Limit.on; onToggled: Limit.toggle() } }
    }
}
