import QtQuick
import qs

// The ground of a row or a key: there at once, and it fades away. `Hover on color {}`
Behavior {
    id: root
    onTargetValueChanged: run.duration = targetValue.a > 0 ? 0 : Theme.t(150)
    ColorAnimation { id: run; easing.type: Easing.OutQuad }
}
