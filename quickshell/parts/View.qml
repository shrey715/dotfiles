import QtQuick
import qs

// One of the things a notch can show. The old one leaves first and the new one follows,
// and each only exists while it can be seen.
Loader {
    id: root
    property bool shown: false
    active: shown || opacity > 0
    enabled: shown
    opacity: shown ? 1 : 0
    scale: shown ? 1 : 0.97
    transformOrigin: Item.Top
    Behavior on opacity {
        SequentialAnimation {
            PauseAnimation { duration: root.shown ? 90 : 0 }
            NumberAnimation { duration: root.shown ? 260 : 150; easing.type: Easing.InOutQuad }
        }
    }
    Behavior on scale { NumberAnimation { duration: root.shown ? 380 : 200; easing.type: Easing.OutCubic } }
}
