import QtQuick
import qs

// How things come and go. Leaving is faster. `Fade on opacity {}`
Behavior {
    id: root
    property int come: 160
    property int go: 100
    property int wait: 0           // before it comes
    onTargetValueChanged: {
        const up = targetValue > targetProperty.object[targetProperty.name];
        pause.duration = up ? Theme.t(wait) : 0;
        run.duration = Theme.t(up ? come : go);
    }
    SequentialAnimation { PauseAnimation { id: pause } NumberAnimation { id: run; easing.type: Easing.OutQuad } }
}
