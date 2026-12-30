import QtQuick
import qs
import qs.parts
import qs.services

// A timer that ended or an alarm. Enter or Escape stops it.
Row {
    id: root
    readonly property var it: Clocks.ringing[0] ?? last
    property var last: null
    onItChanged: if (it) last = it
    height: 76
    spacing: 16
    leftPadding: 24
    rightPadding: 18
    Icon {
        id: bell
        anchors.verticalCenter: parent.verticalCenter
        path: Icons.bell
        size: 26
        color: Theme.second
        SequentialAnimation on rotation { running: Clocks.ringing.length > 0; loops: Animation.Infinite; NumberAnimation { to: 14; duration: 90 } NumberAnimation { to: -14; duration: 160 } NumberAnimation { to: 0; duration: 90 } PauseAnimation { duration: 900 } }
    }
    Column {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(260, Math.max(name.implicitWidth, 90))
        Label { id: name; width: parent.width; text: root.it?.name ?? ""; size: 16; strong: true }
        Label { text: root.it?.note ?? ""; size: 13; color: Theme.soft }
    }
    Pick { anchors.verticalCenter: parent.verticalCenter; text: "Snooze"; onTapped: Clocks.later() }
    Pick { anchors.verticalCenter: parent.verticalCenter; text: "Stop"; main: true; onTapped: Clocks.stop() }
}
