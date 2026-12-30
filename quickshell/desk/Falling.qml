import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs
import qs.services

// Rain or snow on the wallpaper, under the widgets: what the weather is outside, or always. It costs nothing while it isn't
// seen. Snow is slow, so 12 pictures a second are enough for it, and rain gets 20 instead of 60. There is none on battery, in a
// game, while something covers it, or once nobody has touched the computer for two minutes.
PanelWindow {
    id: root
    required property string monitor
    readonly property string kind: Prefs.now.wallWeather !== "live" ? Prefs.now.wallWeather : ({ Rain: "rain", Drizzle: "rain", Thunderstorm: "rain", Snow: "snow" })[Weather.now?.word] ?? ""
    readonly property bool seen: !(Hyprland.monitors.values.find(m => m.name === monitor)?.activeWorkspace?.toplevels.values.length)
    readonly property bool on: kind !== "" && seen && Power.plugged && !Saver.on && !Game.on && !away.isIdle && Theme.pace > 0
    IdleMonitor { id: away; timeout: 120; enabled: root.kind !== "" }
    visible: on || sky.opacity > 0
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "marks"
    Component.onCompleted: Ui.under()
    ShaderEffect {
        id: sky
        anchors.fill: parent
        opacity: root.on ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.t(600) } }
        readonly property real wide: width
        readonly property real high: height
        property real time: 0
        property real snow: 0
        readonly property real heavy: Weather.now?.word === "Drizzle" ? 0.3 : 0.55
        readonly property color color: Qt.alpha(Theme.light ? Theme.ground : Theme.ink, 0.8)
        fragmentShader: Qt.resolvedUrl("../parts/weather.frag.qsb")
        // What is falling stays the same while it fades out.
        Connections { target: root; function onKindChanged(): void { sky.follow(); } }
        function follow(): void { if (root.kind) snow = root.kind === "snow" ? 1 : 0; }
        Component.onCompleted: follow()
        Timer { interval: sky.snow ? 83 : 50; repeat: true; running: root.on; onTriggered: sky.time = (sky.time + interval / 1000) % 3600 }
    }
}
