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
    Fade on opacity { wait: Ui.keyed ? 0 : 50; come: Ui.keyed ? 70 : 170; go: 70 }
    Glide on scale { time: Ui.keyed ? 0.14 : 0.26; shrink: 0.14 }
}
