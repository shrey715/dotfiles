pragma ComponentBehavior: Bound

import QtQuick
import qs

// Rows of { icon, text, key, on, bad, run } in a panel. `false` in the list is left out, "line" draws one. Not a Menu of Qt:
// that one floats over a window, and here the panel itself is the menu and grows with it. The rows are Qt's.
Column {
    id: root
    property var rows: []
    signal ran
    width: 272
    spacing: 2
    function step(ahead: bool): void { const now = Window.activeFocusItem; (now ? now.nextItemInFocusChain(ahead) : null)?.forceActiveFocus(ahead ? Qt.TabFocusReason : Qt.BacktabFocusReason); }
    Keys.onDownPressed: step(true)
    Keys.onUpPressed: step(false)

    Repeater {
        model: root.rows.filter(Boolean)
        MenuRow { required property var modelData; row: modelData; width: root.width; onClicked: { Ui.close(); const run = row.run; root.ran(); run(); } }
    }
}
