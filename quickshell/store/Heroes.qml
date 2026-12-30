pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.parts
import qs.services

// A few apps, one large card at a time. It goes on by itself until you point at it.
Item {
    id: root
    property var apps: []
    property int at: 0
    height: 336
    function go(by: int): void { at = (at + by + apps.length) % apps.length; }
    Timer { interval: 7000; repeat: true; running: root.visible && Store.shown && root.apps.length > 1 && !over.hovered && Theme.pace > 0; onTriggered: root.go(1) }
    HoverHandler { id: over }
    Item {
        id: stage
        width: parent.width
        height: 300
        clip: true
        Repeater {
            model: root.apps
            Ground {
                id: card
                required property var modelData
                required property int index
                // The one before leaves to the left, and the next comes from the right.
                readonly property int away: { const n = root.apps.length; let d = index - root.at; if (d > n / 2) d -= n; if (d < -n / 2) d += n; return d; }
                width: stage.width
                height: 300
                x: away * (stage.width + 16)
                visible: Math.abs(away) <= 1
                Behavior on x { enabled: Math.abs(card.away) <= 1; NumberAnimation { duration: Theme.t(620); easing.type: Easing.OutQuint } }
                tone: modelData.color
                Column {
                    x: 36
                    width: shot.visible ? parent.width * 0.42 : parent.width - 72
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 10
                    Face { size: 72; icon: card.modelData.icon; name: card.modelData.name }
                    Label { width: parent.width; topPadding: 6; text: card.modelData.name; size: 32; strong: true; value: false; color: card.ink }
                    Label { width: parent.width; text: card.modelData.text; size: 15; value: false; wrapMode: Text.Wrap; maximumLineCount: 2; color: Qt.alpha(card.ink, 0.82) }
                    Item { width: 1; height: 4 }
                    Get { large: true; name: card.modelData.name; from: Store.here(card.modelData) ?? card.modelData.from[0]; on: card.ink; under: card.face }
                }
                Image {
                    id: shot
                    readonly property real most: parent.width * 0.5 - 36
                    visible: root.width > 640
                    anchors { right: parent.right; rightMargin: 36; verticalCenter: parent.verticalCenter }
                    width: Math.min(most, 252 * (implicitWidth || 16) / (implicitHeight || 9))
                    height: 252
                    source: Math.abs(card.away) <= 1 ? card.modelData.shots[0] ?? "" : ""
                    sourceSize.height: 504
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    cache: false
                    opacity: status === Image.Ready ? 1 : 0
                    Fade on opacity { come: 320 }
                }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: Store.show(card.modelData) }
            }
        }
    }
    Button { anchors { right: next.left; rightMargin: 4; verticalCenter: pager.verticalCenter } size: 28; flat: true; icon: Icons.back; onTapped: root.go(-1) }
    Button { id: next; anchors { right: parent.right; verticalCenter: pager.verticalCenter } size: 28; flat: true; icon: Icons.more; onTapped: root.go(1) }
    Row {
        id: pager
        anchors { left: parent.left; leftMargin: 4; bottom: parent.bottom; bottomMargin: 4 }
        spacing: 7
        Repeater { model: root.apps.length; Rectangle { id: dot; required property int index; readonly property bool on: root.at === index; width: on ? 26 : 8; height: 8; radius: 4; color: on ? Theme.ink : Theme.mix(0.3); Glide on width { time: 0.3 } Behavior on color { ColorAnimation { duration: Theme.t(200) } } HoverHandler { cursorShape: Qt.PointingHandCursor } TapHandler { margin: 6; onTapped: root.at = dot.index } } }
    }
}
