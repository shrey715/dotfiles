import QtQuick
import Quickshell
import Quickshell.Widgets
import qs
import qs.parts
import qs.services

// Which part of the wallpaper is on the screen: drag it, and come closer with the slider. It is hung once you let go.
Column {
    id: root
    readonly property string file: Paper.now
    property real zoom: 1
    property real across: 0.5
    property real down: 0.5
    function read(): void { const p = Paper.part(file); zoom = p.zoom; across = p.x; down = p.y; }
    Component.onCompleted: read()
    onFileChanged: read()
    function keep(): void { Paper.crop(file, { x: Number(across.toFixed(3)), y: Number(down.toFixed(3)), zoom: Number(zoom.toFixed(2)) }); }
    Timer { id: soon; interval: 350; onTriggered: root.keep() }
    width: parent?.width ?? 0
    spacing: 10

    ClippingRectangle {
        id: view
        width: parent.width
        height: Math.round(width * (Quickshell.screens[0]?.height ?? 9) / (Quickshell.screens[0]?.width ?? 16))
        radius: Theme.r(18)
        color: Theme.raised
        Image {
            id: shot
            readonly property real k: implicitWidth > 0 ? Math.max(view.width / implicitWidth, view.height / implicitHeight) * root.zoom : 1
            width: implicitWidth * k
            height: implicitHeight * k
            x: (view.width - width) * root.across
            y: (view.height - height) * root.down
            source: root.file ? "file://" + root.file : ""
            sourceSize: Qt.size(1200, 0)
            asynchronous: true
            opacity: status === Image.Ready ? 1 : 0
            Fade on opacity { come: 200 }
        }
        MouseArea {
            anchors.fill: parent
            preventStealing: true        // the page would scroll instead
            cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            property point from
            property point was
            onPressed: mouse => { from = Qt.point(mouse.x, mouse.y); was = Qt.point(root.across, root.down); }
            onPositionChanged: mouse => {
                const free = [shot.width - view.width, shot.height - view.height], at = v => Math.max(0, Math.min(1, v));
                if (free[0] > 1) root.across = at(was.x - (mouse.x - from.x) / free[0]);
                if (free[1] > 1) root.down = at(was.y - (mouse.y - from.y) / free[1]);
            }
            onReleased: if (was.x !== root.across || was.y !== root.down) root.keep()
        }
    }
    Slider {
        width: parent.width
        icon: Icons.search
        value: (root.zoom - 1) / 2
        said: Math.round(root.zoom * 100) + "%"
        onMoved: value => { root.zoom = 1 + value * 2; soon.restart(); }
    }
    Pick { visible: root.file in Prefs.now.wallCrops; text: "Reset position"; icon: Icons.again; onTapped: { root.zoom = 1; root.across = root.down = 0.5; root.keep(); } }
}
