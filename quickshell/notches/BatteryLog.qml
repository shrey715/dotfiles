pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.parts
import qs.services

// How full a battery was in the last day or week, of the laptop and of what is connected to it
Rectangle {
    id: root
    property string shown: ""
    property bool week: false
    readonly property var ids: Object.keys(History.devices).sort((a, b) => (b === "laptop") - (a === "laptop"))
    readonly property string which: ids.includes(shown) ? shown : ids[0] ?? ""
    readonly property var it: History.devices[which] ?? null
    visible: it !== null
    width: parent?.width ?? 0
    height: inner.height + 32
    radius: Theme.round
    color: Theme.card; border { width: Theme.hair; color: Theme.line }
    Column {
        id: inner
        x: 18; y: 16
        width: parent.width - 36
        spacing: 12
        Item {
            width: parent.width
            height: 30
            Label { anchors.verticalCenter: parent.verticalCenter; width: parent.width - span.width - 10; text: root.it?.name ?? ""; strong: true }
            Row { id: span; anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 4; Pick { height: 28; text: "Day"; on: !root.week; onClicked: root.week = false } Pick { height: 28; text: "Week"; on: root.week; onClicked: root.week = true } }
        }
        Columns { values: root.which ? (History.devices, History.levels(root.which, root.week ? 168 : 24, 48)) : []; columns: 48; rows: 10; pitch: 7; dot: 5; unlit: 0.08; last: Theme.ink }
        Item { width: 48 * 7; height: 14; Repeater { model: 5; Label { required property int index; x: Math.min(parent.width - width, Math.max(0, index * parent.width / 4 - width / 2)); text: { const d = new Date(Date.now() - (4 - index) / 4 * (root.week ? 168 : 24) * 36e5); return index === 4 ? "Now" : root.week ? Qt.formatDate(d, "ddd") : Prefs.clock(d); } size: 11; color: Theme.soft } } }
        Label { visible: text !== ""; text: root.which ? History.charged(root.which) : ""; size: 12; color: Theme.soft }
        Flow { visible: root.ids.length > 1; width: parent.width; spacing: 6; Repeater { model: root.ids; Pick { required property string modelData; height: 28; text: History.devices[modelData].name; on: root.which === modelData; onClicked: root.shown = modelData } } }
    }
}
