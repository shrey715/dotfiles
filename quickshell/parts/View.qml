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
    // It grows from where you pressed. With the keyboard there is no such place.
    property real from: width / 2
    property real size: shown ? 1 : Ui.keyed ? 0.97 : 0.88
    transform: Scale { origin.x: Ui.keyed ? root.width / 2 : Math.max(0, Math.min(root.width, root.from)); xScale: root.size; yScale: root.size }
    Fade on opacity { wait: Ui.keyed ? 0 : 50; come: Ui.keyed ? 70 : 170; go: 70 }
    Glide on size { time: Ui.keyed ? 0.14 : 0.26; shrink: 0.14 }
}
