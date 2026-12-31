import QtQuick
import qs
import qs.parts
import qs.services

// A time to wait, in steps that make sense. All the way down is never.
Line {
    id: root
    readonly property var steps: [0, 1, 2, 3, 4, 5, 6, 8, 9, 10, 15, 16, 20, 25, 30, 45, 60, 90, 120, 180]
    readonly property int now: Prefs.now[setting]
    function step(by: int): void { const at = steps.reduce((best, s, i) => Math.abs(s - now) < Math.abs(steps[best] - now) ? i : best, 0); Prefs.set(setting, steps[Math.max(0, Math.min(steps.length - 1, at + by))]); }
    Button { anchors.verticalCenter: parent.verticalCenter; size: 30; icon.name: Icons.minus; enabled: root.now > 0; onClicked: root.step(-1) }
    Label { anchors.verticalCenter: parent.verticalCenter; width: 86; horizontalAlignment: Text.AlignHCenter; strong: true; text: !root.now ? "Never" : root.now < 60 ? root.now + " min" : root.now / 60 + (root.now === 60 ? " hour" : " hours") }
    Button { anchors.verticalCenter: parent.verticalCenter; size: 30; icon.name: Icons.plus; onClicked: root.step(1) }
}
