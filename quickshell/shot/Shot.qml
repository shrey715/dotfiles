pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.parts
import qs.services

// The frozen screen. Drag to choose an area, or click a window. Then move it, pull its corners, and press Enter to
// save, E to draw on it, or Ctrl+C to only copy. C alone copies the color under the pointer.
PanelWindow {
    id: root
    visible: Shot.on
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "black"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "screenshot"
    WlrLayershell.keyboardFocus: Shot.on ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    property rect area: Qt.rect(0, 0, 0, 0)
    readonly property bool chosen: Shot.screen === screen.name && area.width > 0 && area.height > 0
    property var under: null
    property bool busy: false       // while the button is down

    onVisibleChanged: { area = Qt.rect(0, 0, 0, 0); under = null; if (visible) { keys.forceActiveFocus(); dusk.restart(); } }

    function windowAt(x: real, y: real): var {
        const w = Shot.windows.find(w => x >= w.at[0] - screen.x && y >= w.at[1] - screen.y && x < w.at[0] - screen.x + w.size[0] && y < w.at[1] - screen.y + w.size[1]);
        return w ? fit(w.at[0] - screen.x, w.at[1] - screen.y, w.size[0], w.size[1]) : null;
    }
    function fit(x: real, y: real, w: real, h: real): rect {
        const left = Math.max(0, Math.round(x)), top = Math.max(0, Math.round(y));
        return Qt.rect(left, top, Math.min(width, Math.round(x + w)) - left, Math.min(height, Math.round(y + h)) - top);
    }
    function all(): void { Shot.screen = screen.name; area = Qt.rect(0, 0, width, height); }
    readonly property real k: frozen.implicitWidth / width || 1     // pixels of the picture for one of the screen
    function finish(how: string): void {
        if (!chosen) all();
        if (Shot.video) return film();
        Shot.finish(screen.name, Math.round(area.x * k), Math.round(area.y * k), Math.round(area.width * k), Math.round(area.height * k), how);
    }
    function film(): void {
        const whole = area.width >= width && area.height >= height, a = area;
        Shot.cancel();
        Record.start(screen.name, whole ? "" : `${Math.round(screen.x + a.x)},${Math.round(screen.y + a.y)} ${Math.round(a.width)}x${Math.round(a.height)}`, Shot.options);
    }
    Connections {
        target: Shot
        function onWhatChanged(): void { if (!Shot.on) return; if (Shot.what !== "screen") root.area = Qt.rect(0, 0, 0, 0); else if (root.screen.name === Ui.here) root.all(); }
    }

    Image {
        id: frozen
        anchors.fill: parent
        cache: false
        source: Shot.on ? "file://" + Shot.picture(root.screen.name) : ""
    }

    // Everything outside is darker. From one window to the next the bright part glides, and while you drag it is where you are.
    component Shade: Rectangle { color: "#000000"; opacity: root.dark }
    property real dark: 0
    NumberAnimation { id: dusk; target: root; property: "dark"; from: 0; to: 0.5; duration: Theme.t(180); easing.type: Easing.OutQuad }
    readonly property rect goal: chosen ? area : under && !busy ? under : Qt.rect(0, 0, 0, 0)
    // Not on the way from one to the next, across the gap between them
    onGoalChanged: if (goal.width > 0 || busy || !Shot.on) { gap.stop(); hole.go(goal); } else gap.restart()
    Timer { id: gap; interval: 130; onTriggered: hole.go(root.goal) }
    Item {
        id: hole
        property bool soft: false
        function go(to: rect): void {
            const none = to.width <= 0, far = Math.abs(to.x - x) + Math.abs(to.y - y) + Math.abs(to.width - width) + Math.abs(to.height - height) > 22;
            if (!none && width < 1) { soft = false; x = to.x + to.width / 2; y = to.y + to.height / 2; }
            soft = Shot.on && !root.busy && far;
            x = none ? x + width / 2 : to.x;
            y = none ? y + height / 2 : to.y;
            width = none ? 0 : to.width;
            height = none ? 0 : to.height;
        }
        Glide on x { enabled: hole.soft; named: "shot" }
        Glide on y { enabled: hole.soft; named: "shot" }
        Glide on width { enabled: hole.soft; named: "shot" }
        Glide on height { enabled: hole.soft; named: "shot" }
    }
    readonly property rect bright: hole.width < 1 || hole.height < 1 ? Qt.rect(0, 0, 0, 0) : Qt.rect(Math.round(hole.x), Math.round(hole.y), Math.round(hole.width), Math.round(hole.height))
    Shade { width: parent.width; height: root.bright.height ? root.bright.y : parent.height }
    Shade { y: root.bright.y + root.bright.height; width: parent.width; height: root.bright.height ? parent.height - y : 0 }
    Shade { y: root.bright.y; width: root.bright.x; height: root.bright.height }
    Shade { x: root.bright.x + root.bright.width; y: root.bright.y; width: parent.width - x; height: root.bright.height }
    Rectangle { visible: root.bright.width > 0; x: root.bright.x - 1; y: root.bright.y - 1; width: root.bright.width + 2; height: root.bright.height + 2; color: "transparent"; border { width: 1; color: Theme.ink } }

    Item {
        id: keys
        focus: true
        Keys.onPressed: event => {
            const step = event.modifiers & Qt.ShiftModifier ? 10 : 1, a = root.area;
            if (event.key === Qt.Key_Escape) root.chosen ? root.area = Qt.rect(0, 0, 0, 0) : Shot.cancel();
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) root.finish("save");
            else if (event.key === Qt.Key_C && event.modifiers & Qt.ControlModifier) root.finish("copy");
            else if (event.key === Qt.Key_C && loupe.visible) { Quickshell.execDetached(["wl-copy", "--", loupe.hex]); Shot.cancel(); Ui.show({ kind: "words", icon: Icons.drop, text: loupe.hex + " copied" }, 1800); }
            else if (event.key === Qt.Key_E && !Shot.video) root.finish("edit");
            else if (event.key === Qt.Key_V) Shot.video = !Shot.video;
            else if (event.key === Qt.Key_A && event.modifiers & Qt.ControlModifier) root.all();
            else if (root.chosen && event.key === Qt.Key_Left) root.area = root.fit(Math.max(0, a.x - step), a.y, a.width, a.height);
            else if (root.chosen && event.key === Qt.Key_Right) root.area = root.fit(Math.min(root.width - a.width, a.x + step), a.y, a.width, a.height);
            else if (root.chosen && event.key === Qt.Key_Up) root.area = root.fit(a.x, Math.max(0, a.y - step), a.width, a.height);
            else if (root.chosen && event.key === Qt.Key_Down) root.area = root.fit(a.x, Math.min(root.height - a.height, a.y + step), a.width, a.height);
            else return;
            event.accepted = true;
        }
    }

    MouseArea {
        id: hand
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        property point start
        property rect was
        property string grip: ""    // new, move, or sides such as "tl"
        property bool pulled: false

        function gripAt(x: real, y: real): string {
            if (Shot.what === "window") return "window";
            if (!root.chosen) return "new";
            const a = root.area, near = 14;
            if (x < a.x - near || y < a.y - near || x > a.x + a.width + near || y > a.y + a.height + near) return "new";
            const sides = (Math.abs(y - a.y) < near ? "t" : Math.abs(y - a.y - a.height) < near ? "b" : "") + (Math.abs(x - a.x) < near ? "l" : Math.abs(x - a.x - a.width) < near ? "r" : "");
            return sides || "move";
        }
        cursorShape: ({ move: Qt.SizeAllCursor, t: Qt.SizeVerCursor, b: Qt.SizeVerCursor, l: Qt.SizeHorCursor, r: Qt.SizeHorCursor, tl: Qt.SizeFDiagCursor, br: Qt.SizeFDiagCursor, tr: Qt.SizeBDiagCursor, bl: Qt.SizeBDiagCursor })[pressed ? grip : gripAt(mouseX, mouseY)] ?? Qt.CrossCursor

        onPressed: mouse => {
            if (mouse.button === Qt.RightButton) return Shot.cancel();
            grip = gripAt(mouse.x, mouse.y);
            start = Qt.point(mouse.x, mouse.y);
            was = root.area;
            pulled = false;
            root.busy = true;
            Shot.screen = root.screen.name;
        }
        onPositionChanged: mouse => {
            if (!pressed) { root.under = root.windowAt(mouse.x, mouse.y); return; }
            if (grip === "window") return;
            const dx = mouse.x - start.x, dy = mouse.y - start.y;
            if (!pulled && Math.hypot(dx, dy) < 5) return;
            pulled = true;
            if (grip === "new") root.area = root.fit(Math.min(start.x, mouse.x), Math.min(start.y, mouse.y), Math.abs(dx), Math.abs(dy));
            else if (grip === "move") root.area = Qt.rect(Math.max(0, Math.min(root.width - was.width, was.x + dx)), Math.max(0, Math.min(root.height - was.height, was.y + dy)), was.width, was.height);
            else {
                let x1 = was.x, y1 = was.y, x2 = was.x + was.width, y2 = was.y + was.height;
                if (grip.includes("l")) x1 += dx;
                if (grip.includes("r")) x2 += dx;
                if (grip.includes("t")) y1 += dy;
                if (grip.includes("b")) y2 += dy;
                root.area = root.fit(Math.min(x1, x2), Math.min(y1, y2), Math.abs(x2 - x1), Math.abs(y2 - y1));
            }
        }
        onReleased: mouse => {
            root.busy = false;
            // A click without dragging takes the window under it.
            if (!pulled && (grip === "new" || grip === "window") && mouse.button === Qt.LeftButton) root.area = root.windowAt(mouse.x, mouse.y) ?? Qt.rect(0, 0, 0, 0);
        }
        onDoubleClicked: if (root.chosen) root.finish("save")
    }

    // Corners to pull
    Repeater {
        model: root.chosen ? [[0, 0], [1, 0], [0, 1], [1, 1]] : []
        Rectangle { required property var modelData; x: root.area.x + root.area.width * modelData[0] - 5; y: root.area.y + root.area.height * modelData[1] - 5; width: 10; height: 10; radius: 5; color: Theme.ink; border { width: 2; color: Theme.ground } }
    }

    // What is under the pointer, much larger. It keeps to the side with more room.
    Loupe {
        id: loupe
        visible: Shot.on && hand.containsMouse && !(hand.pressed && hand.grip === "move") && Shot.what === "area" && !Shot.video
        picture: frozen.source
        whole: Qt.size(frozen.implicitWidth, frozen.implicitHeight)
        px: Math.floor(hand.mouseX * root.k)
        py: Math.floor(hand.mouseY * root.k)
        x: hand.mouseX + 26 + width > root.width ? hand.mouseX - width - 26 : hand.mouseX + 26
        y: hand.mouseY + 26 + height > root.height ? hand.mouseY - height - 26 : hand.mouseY + 26
    }

    // What to do with it. Below the area, above it, or inside when there is no room.
    Rectangle {
        id: bar
        readonly property real below: root.area.y + root.area.height + 14
        readonly property real over: root.area.y - height - 14
        visible: opacity > 0
        opacity: root.chosen && !root.busy ? 1 : 0
        Fade on opacity {}
        x: Math.max(12, Math.min(root.width - width - 12, root.area.x + root.area.width / 2 - width / 2))
        y: below + height + 120 < root.height ? below : over > 12 ? over : Math.min(root.height - height - 124, root.area.y + root.area.height - height - 18)
        width: tools.width + 20
        height: 56
        radius: Theme.r(28)
        color: Theme.ground
        border { width: 1; color: Theme.raised }
        MouseArea { anchors.fill: parent }

        Row {
            id: tools
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            Label { anchors.verticalCenter: parent.verticalCenter; leftPadding: 10; rightPadding: 8; text: Math.round(root.area.width * root.k) + " × " + Math.round(root.area.height * root.k); size: 13; color: Theme.soft }
            Repeater {
                model: Shot.video ? [{ text: "Record", red: true, how: "" }] : [{ text: "Copy", how: "copy" }, { text: "Edit", how: "edit" }, { text: "Save", main: true, how: "save" }]
                Rectangle {
                    id: tool
                    required property var modelData
                    width: name.implicitWidth + (modelData.red ? 46 : 30)
                    height: 36
                    radius: Theme.knob(36)
                    color: modelData.red ? Theme.alert : modelData.main ? Theme.accent : over.hovered ? Qt.lighter(Theme.raised, 1.35) : Theme.raised
                    Behavior on color { ColorAnimation { duration: Theme.fast } }
                    Rectangle { visible: !!tool.modelData.red; x: 15; anchors.verticalCenter: parent.verticalCenter; width: 10; height: 10; radius: 5; color: Theme.ground }
                    Label { id: name; x: tool.modelData.red ? 31 : 15; anchors.verticalCenter: parent.verticalCenter; text: tool.modelData.text; size: 13; strong: true; color: tool.modelData.red ? Theme.over(Theme.alert) : tool.modelData.main ? Theme.upon : Theme.ink }
                    HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.finish(tool.modelData.how) }
                }
            }
        }
    }
    Modes {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 44 }
        visible: opacity > 0
        opacity: root.busy ? 0 : 1
        Fade on opacity {}
    }
}
