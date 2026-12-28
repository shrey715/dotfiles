import QtQuick
import qs
import qs.notches
import qs.parts
import qs.services

Column {
    spacing: 22
    Panel { width: parent.width; SoundPanel {} }
    Group {
        title: "Volume"
        Line { name: "Step"; Choice { setting: "soundStep"; values: [1, 2, 5, 10].map(v => ({ text: v + "%", value: v })) } }
        Line { name: "Maximum"; Choice { setting: "soundMost"; values: [100, 125, 150].map(v => ({ text: v + "%", value: v })) } }
        Line {
            visible: Audio.two
            name: "Balance"
            Slider { anchors.verticalCenter: parent.verticalCenter; width: 330; icon: Icons.even; value: (Audio.side + 1) / 2; said: Math.abs(Audio.side) < 0.02 ? "Center" : (Audio.side < 0 ? "L " : "R ") + Math.round(Math.abs(Audio.side) * 100); onMoved: value => Audio.lean(Math.abs(value - 0.5) < 0.03 ? 0 : value * 2 - 1) }
        }
        Line { name: "Test"; Pick { anchors.verticalCenter: parent.verticalCenter; text: "Left"; onTapped: Audio.play("audio-channel-front-left", "") } Pick { anchors.verticalCenter: parent.verticalCenter; text: "Right"; onTapped: Audio.play("audio-channel-front-right", "") } }
    }
    Group {
        title: "Sounds"
        Line { name: "Notifications"; Flip { setting: "soundNotice" } }
        Line { name: "Volume change"; Flip { setting: "soundVolume" } }
        Line { name: "Charger"; Flip { setting: "soundPlug" } }
    }
    Group {
        title: "Music"
        Line { name: "Lyrics from lrclib.net"; Flip { setting: "lyrics" } }
    }
    Group {
        title: "Microphone"
        Line { name: "Push to talk"; Choice { setting: "talkKey"; values: [{ text: "Off", value: "" }, { text: "Right Ctrl", value: "Control_R" }, { text: "F9", value: "F9" }, { text: "F10", value: "F10" }, { text: "Pause", value: "Pause" }] } }
    }
}
