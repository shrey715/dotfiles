import QtQuick
import qs

// An icon that grows for a moment when what it stands for changes.
SequentialAnimation {
    id: root
    property Item of
    NumberAnimation { target: root.of; property: "scale"; to: 1.22; duration: Theme.t(110); easing.type: Easing.OutQuad }
    NumberAnimation { target: root.of; property: "scale"; to: 1; duration: Theme.t(260); easing.type: Easing.OutBack }
}
