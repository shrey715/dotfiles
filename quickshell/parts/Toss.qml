import QtQuick

// What you hold with the pointer or your fingers: how fast it was when you let go, and where that would have taken it.
QtObject {
    id: root
    property var seen: []          // [ms, x, y], for the last moment
    property real x: 0             // the speed at the end, in pixels a second
    property real y: 0
    function start(): void { seen = []; x = y = 0; }
    function at(px: real, py: real): void {
        const now = Date.now();
        while (seen.length > 1 && now - seen[0][0] > 80) seen.shift();
        seen.push([now, px, py]);
    }
    // Held still at the end is not thrown.
    function stop(): void {
        const a = seen[0], b = seen[seen.length - 1], ms = b ? b[0] - a[0] : 0, late = b ? Date.now() - b[0] : 0;
        const fast = ms > 8 && late < 50;
        x = fast ? (b[1] - a[1]) / ms * 1000 : 0;
        y = fast ? (b[2] - a[2]) / ms * 1000 : 0;
        seen = [];
    }
    // How much further a speed goes until it has died down
    function reach(speed: real): real { return speed * 0.16; }
    // Past an end things follow less and less, and come back when you let go.
    function soft(value: real, low: real, high: real): real {
        const give = n => Math.pow(n, 0.7);
        return value < low ? low - give(low - value) : value > high ? high + give(value - high) : value;
    }
}
