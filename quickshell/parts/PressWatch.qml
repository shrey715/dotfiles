import QtQuick
import qs

// Lies over a window and sees every press in it, without taking any.
Item {
    id: root
    anchors.fill: parent
    z: 1000
    PointHandler {
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onActiveChanged: {
            Ui.down = active;
            if (!active) { if (Ui.sliding) Ui.fingerUp(); Ui.sliding = false; return; }
            Ui.holder = root.Window.window;
            Ui.sliding = Ui.inMenu = false;
            Ui.spot = Ui.finger = point.scenePosition;
            Ui.fingerDown();
        }
        onPointChanged: {
            if (!active) return;
            Ui.finger = point.scenePosition;
            if (!Ui.inMenu && Math.hypot(Ui.finger.x - Ui.spot.x, Ui.finger.y - Ui.spot.y) > 14) Ui.sliding = true;
            if (Ui.sliding) Ui.fingerMoved();
        }
    }
}
