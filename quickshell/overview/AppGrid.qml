pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs
import qs.parts
import qs.services

// Every app from A to Z, with the ones you opened last on top. The launcher shows it until you type.
Item {
    id: root
    property var recent: []                 // ids, the latest first
    readonly property int columns: 7
    readonly property int tall: 100
    readonly property real cell: Math.floor((width - 54) / columns)
    signal opened(entry: var)

    readonly property var apps: DesktopEntries.applications.values.filter(a => !a.noDisplay).sort((a, b) => a.name.localeCompare(b.name))
    readonly property var last: recent.map(id => apps.find(a => a.id === id)).filter(Boolean).slice(0, columns)
    readonly property var letters: [...new Set(apps.map(a => letter(a)))]
    function letter(app: var): string { const l = app.name.charAt(0).toUpperCase(); return /[A-Z]/.test(l) ? l : "#"; }

    // The last ones and all of them count as one list.
    property int at: 0
    readonly property var chosen: at < last.length ? last[at] : apps[at - last.length] ?? null
    function move(x: int, y: int): void {
        const own = last.length;
        let next = at + x;
        if (y) {
            if (at < own) next = y > 0 ? own + Math.min(at, apps.length - 1) : at;
            else if (at - own + y * columns < 0) next = own ? Math.min(at - own, own - 1) : at;
            else next = at + y * columns;
        }
        at = Math.max(0, Math.min(own + apps.length - 1, next));
        // Kept in sight
        const row = at < own ? 0 : list.y + Math.floor((at - own) / columns) * tall, top = at < own ? 0 : row - 12, bottom = row + tall + 12;
        if (top < view.contentY) glide(top); else if (bottom > view.contentY + view.height) glide(bottom - view.height);
    }
    function glide(to: real): void { slide.to = Math.max(0, Math.min(view.contentHeight - view.height, to)); slide.restart(); }
    NumberAnimation { id: slide; target: view; property: "contentY"; duration: Theme.t(200); easing.type: Easing.OutCubic }
    // The pointer chooses once it moves, not because the window opened under it.
    property var rest: null
    function moved(at: point): bool { if (!rest) { rest = at; return false; } return Math.abs(at.x - rest.x) + Math.abs(at.y - rest.y) > 4; }

    component App: Item {
        id: app
        property var entry
        property int place
        readonly property bool on: root.at === place
        width: root.cell
        height: root.tall
        Rectangle { anchors { fill: parent; margins: 3 } radius: Theme.r(20); color: app.on ? Theme.raised : "transparent"; Behavior on color { ColorAnimation { duration: Theme.fast } } }
        Image { id: picture; anchors.horizontalCenter: parent.horizontalCenter; y: 13; width: 50; height: 50; source: Apps.picture(app.entry?.icon ?? ""); sourceSize: Qt.size(100, 100); asynchronous: true }
        Label { anchors.horizontalCenter: parent.horizontalCenter; y: 71; width: Math.min(implicitWidth, parent.width - 14); text: app.entry?.name ?? ""; size: 12; color: app.on ? Theme.ink : Theme.soft }
        HoverHandler { cursorShape: Qt.PointingHandCursor; onPointChanged: if (hovered && root.moved(point.scenePosition)) root.at = app.place }
        TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.opened(app.entry) }
    }
    Flickable {
        id: view
        anchors { fill: parent; rightMargin: 40 }
        contentHeight: all.height + 14
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Column {
            id: all
            x: 10
            Label { visible: root.last.length > 0; leftPadding: 12; topPadding: 12; bottomPadding: 2; text: "Recent"; size: 12; color: Theme.soft }
            Row { Repeater { model: root.last; App { required property var modelData; required property int index; entry: modelData; place: index } } }
            Item { width: 1; height: 8 }
            Rectangle { visible: root.last.length > 0; x: 8; width: root.columns * root.cell - 16; height: 1; color: Theme.card; border { width: Theme.hair; color: Theme.line } }
            Item { width: 1; height: 8 }
            // Only what can be seen is made.
            Item {
                id: list
                width: root.columns * root.cell
                height: Math.ceil(root.apps.length / root.columns) * root.tall
                readonly property int first: Math.max(0, Math.floor((view.contentY - y) / root.tall)) * root.columns
                Repeater {
                    model: Math.min(root.apps.length, (Math.ceil(view.height / root.tall) + 1) * root.columns)
                    App {
                        required property int index
                        // The same few are used again and again, each for the next app of its place.
                        readonly property int count: (Math.ceil(view.height / root.tall) + 1) * root.columns
                        readonly property int number: index + Math.max(0, Math.ceil((list.first - index) / count)) * count
                        visible: number < root.apps.length
                        entry: root.apps[number] ?? null
                        place: root.last.length + number
                        x: number % root.columns * root.cell
                        y: Math.floor(number / root.columns) * root.tall
                    }
                }
            }
        }
    }
    // The letters there are. Those in sight are bright, and a click goes to one.
    Column {
        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        Repeater {
            model: root.letters
            Label {
                id: mark
                required property string modelData
                readonly property int from: root.apps.findIndex(a => root.letter(a) === modelData)
                readonly property int to: root.apps.length - 1 - [...root.apps].reverse().findIndex(a => root.letter(a) === modelData)

                readonly property bool seen: list.y + (Math.floor(to / root.columns) + 1) * root.tall - 20 > view.contentY && list.y + Math.floor(from / root.columns) * root.tall + 40 < view.contentY + view.height
                width: 24
                height: Math.min(20, (root.height - 30) / root.letters.length)
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: modelData
                size: 12
                strong: seen
                color: seen || over.hovered ? Theme.ink : Theme.soft
                HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: { root.glide(list.y + Math.floor(mark.from / root.columns) * root.tall - 12); root.at = root.last.length + mark.from; } }
            }
        }
    }
}
