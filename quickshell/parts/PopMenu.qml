pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Templates as T
import qs

// The menu under the pointer, in Files and while you arrange things: Qt's Menu, drawn our way. A click beside it or Escape closes it, and the arrow keys go along it.
T.Menu {
    id: root
    property var rows: []
    property var then: null             // what was chosen. It runs once the menu is gone and the keyboard is back
    signal gone
    function show(list: var, x: real, y: real): void { then = null; rows = list.filter(Boolean); popup(x, y); }
    onClosed: { gone(); const run = then; then = null; run?.(); }

    transformOrigin: T.Popup.TopLeft
    margins: 8
    padding: 8
    implicitWidth: 288
    implicitHeight: contentItem.implicitHeight + 16
    background: Rectangle { radius: Theme.row(14) + 8; color: Theme.card; border { width: Theme.hair || 1; color: Theme.hair ? Theme.line : Theme.raised } }
    contentItem: ListView { id: all; implicitHeight: root.rows.reduce((sum, r) => sum + (r === "line" ? 13 : 38) + spacing, -spacing); model: root.contentModel; currentIndex: root.currentIndex; spacing: 2; clip: true; interactive: implicitHeight > height; Free { view: all } }
    // It unfolds from where the pointer is.
    enter: Transition { ParallelAnimation { NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.t(160); easing.type: Easing.OutQuad } NumberAnimation { property: "scale"; from: 0.94; to: 1; duration: Theme.t(240); easing.type: Easing.OutQuint } } }
    exit: Transition { NumberAnimation { property: "opacity"; to: 0; duration: Theme.t(80); easing.type: Easing.OutQuad } }
    Instantiator {
        model: root.rows
        MenuRow { required property var modelData; row: modelData; onClicked: root.then = row.run }
        onObjectAdded: (index, object) => root.insertItem(index, object)
        onObjectRemoved: (index, object) => root.removeItem(object)
    }
}
