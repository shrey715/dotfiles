import QtQuick
import qs
import qs.parts
import qs.services

Column {
    id: root
    spacing: 22
    readonly property var speeds: [{ text: "0.5×", value: 0.5 }, { text: "1×", value: 1 }, { text: "1.5×", value: 1.5 }, { text: "2×", value: 2 }, { text: "3×", value: 3 }]
    Group {
        title: "General"
        Slider { width: parent.width; icon: Icons.arrow; value: (Prefs.now.mouseSpeed + 1) / 2; said: (Prefs.now.mouseSpeed > 0 ? "+" : "") + Math.round(Prefs.now.mouseSpeed * 100); onMoved: value => Prefs.set("mouseSpeed", Math.abs(value - 0.5) < 0.02 ? 0 : Math.round(value * 40 - 20) / 20) }
        Line { name: "Acceleration"; Switch { anchors.verticalCenter: parent.verticalCenter; on: !Prefs.now.mouseSteady; onToggled: Prefs.set("mouseSteady", on) } }
        Line { name: "Middle-click paste"; Flip { setting: "middlePaste" } }
    }
    Group {
        title: "Mouse"
        Line { name: "Scroll speed"; Choice { setting: "mouseScroll"; values: root.speeds } }
        Line { name: "Natural scrolling"; Flip { setting: "mouseNatural" } }
        Line { name: "Left-handed"; Flip { setting: "mouseLeft" } }
    }
    Group {
        title: "Touchpad"
        Line { name: "Scroll speed"; Choice { setting: "padScroll"; values: root.speeds } }
        Line { name: "Natural scrolling"; Flip { setting: "padNatural" } }
        Line { name: "Tap to click"; Flip { setting: "padTap" } }
        Line { name: "Tap and drag"; Flip { setting: "padDrag" } }
        Line { name: "Drag lock"; Flip { setting: "padLock" } }
        Line { name: "Right click"; Choice { setting: "padFingers"; values: [{ text: "Two fingers", value: true }, { text: "Bottom right corner", value: false }] } }
        Line { name: "Middle-click emulation"; Flip { setting: "padMiddle" } }
        Line { name: "Disable while typing"; Flip { setting: "padTyping" } }
    }
    Column { width: parent.width; spacing: 8; Label { x: 4; text: "Per device"; size: 13; color: Theme.soft } Devices {} }
}
