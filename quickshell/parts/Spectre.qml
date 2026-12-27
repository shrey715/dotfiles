import QtQuick
import qs
import qs.services

// Music as columns of dots, with the top one red.
Columns {
    id: root
    property bool watching: true

    values: { const bars = Spectrum.bars, all = []; if (bars.length) for (let i = 0; i < columns; i++) all.push(bars[Math.floor(i * 40 / columns)] ?? 0); return all; }

    // Counted at most once, however often this changes before it is ready.
    property bool counted: false
    onWatchingChanged: count(watching)
    Component.onCompleted: count(watching)
    Component.onDestruction: count(false)
    function count(on: bool): void { if (on !== counted) { counted = on; Spectrum.watchers += on ? 1 : -1; } }
}
