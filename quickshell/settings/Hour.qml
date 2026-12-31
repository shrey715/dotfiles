import QtQuick
import qs
import qs.parts
import qs.services

// A time of the day, in steps of half an hour.
Row {
    id: root
    property string setting
    readonly property int minutes: { const [h, m] = Prefs.now[setting].split(":").map(Number); return h * 60 + m; }
    function step(by: int): void { const t = (minutes + by + 1440) % 1440; Prefs.set(setting, String(Math.floor(t / 60)).padStart(2, "0") + ":" + String(t % 60).padStart(2, "0")); }
    height: 46
    spacing: 10
    Button { anchors.verticalCenter: parent.verticalCenter; size: 30; icon.name: Icons.back; onClicked: root.step(-30) }
    Dots { anchors.verticalCenter: parent.verticalCenter; text: Prefs.now[root.setting]; pitch: 3; dot: 2; unlit: 0; colon: Theme.second }
    Button { anchors.verticalCenter: parent.verticalCenter; size: 30; icon.name: Icons.more; onClicked: root.step(30) }
}
