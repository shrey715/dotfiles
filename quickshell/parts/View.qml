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
    // It goes by the value it is on its way to: `shown` would still be the old one when the animation starts.
    Behavior on opacity {
        id: fade
        SequentialAnimation {
            PauseAnimation { duration: fade.targetValue ? 90 : 0 }
            NumberAnimation { duration: fade.targetValue ? 260 : 80; easing.type: fade.targetValue ? Easing.InOutQuad : Easing.OutQuad }
        }
    }
    Behavior on scale { id: grow; NumberAnimation { duration: grow.targetValue === 1 ? 380 : 200; easing.type: Easing.OutCubic } }
}
