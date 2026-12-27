import QtQuick
import qs.parts
import qs.services

// A setting that is on or off.
Switch {
    property string setting
    anchors.verticalCenter: parent?.verticalCenter
    on: Prefs.now[setting]
    onToggled: Prefs.set(setting, !on)
}
