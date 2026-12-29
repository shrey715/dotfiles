import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.services

// A new wallpaper comes through growing dots, or at once. This window lies on the old one, and is gone when hyprpaper
// shows the new.
PanelWindow {
    id: root
    required property string monitor
    property string file: ""
    function hang(): void { Paper.show(monitor, file); after.restart(); }

    Connections {
        target: Paper
        function onTurned(monitor: string, file: string): void {
            if (monitor !== root.monitor) return;
            after.stop();
            go.stop();
            root.file = "";
            shade.progress = 0;
            root.file = file;
        }
    }
    visible: file !== ""
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "dissolve"

    Image {
        id: picture
        anchors.fill: parent
        source: root.file ? "file://" + root.file : ""
        sourceSize: Qt.size(root.screen.width * root.screen.devicePixelRatio, 0)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        layer.enabled: root.visible
        layer.effect: ShaderEffect {
            readonly property real progress: shade.progress
            readonly property real wide: picture.width
            readonly property real high: picture.height
            readonly property real cell: 18
            fragmentShader: Qt.resolvedUrl("../parts/dissolve.frag.qsb")
        }
        onStatusChanged: if (status === Image.Ready) go.restart(); else if (status === Image.Error) { Paper.show(root.monitor, root.file); root.file = ""; }
    }
    QtObject { id: shade; property real progress: 0 }
    SequentialAnimation {
        id: go
        NumberAnimation { target: shade; property: "progress"; from: 0; to: 1; duration: Paper.dots ? 1300 : 0; easing.type: Easing.InOutSine }
        PauseAnimation { duration: Theme.t(150) }     // until all of it is really on the screen
        onFinished: root.hang()
    }
    Timer { id: after; interval: 1200; onTriggered: root.file = "" }
}
