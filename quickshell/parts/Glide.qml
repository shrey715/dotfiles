import QtQuick
import qs
import "spring.js" as Spring

// How things move: a spring. Sent somewhere else on the way, it goes on with the speed it has. `Glide on x {}`
Behavior {
    id: root
    property real time: 0.22       // how soon it is there, in seconds
    property real shrink: time     // the same for a value that gets smaller, because what closes can be faster
    property real bounce: 0        // 0 never goes too far. What was thrown may, a little: 0.2
    property real push: 0          // the speed something was let go with, a second. It counts once
    property int wait: 0           // before it shrinks, in ms
    property string named: ""      // one that Settings can turn off by itself (Theme.moves)

    property var trip: null        // the movement under way
    onTargetValueChanged: {
        const is = targetProperty.name.split(".").reduce((o, n) => o[n], targetProperty.object), by = targetValue - is;
        const speed = push || (run.running && trip ? trip.by * Spring.at(trip, Date.now() - trip.start)[1] : 0);
        push = 0;
        if (!by || !Theme.moves(named)) { trip = null; run.duration = 0; return; }
        const w = 2 * Math.PI / ((by < 0 ? shrink : time) * Theme.pace);
        trip = { by, w, u: speed / by, bounce, wait: by < 0 && !speed ? wait * Theme.pace : 0, start: Date.now() };
        run.duration = Spring.length(trip);
        run.easing.bezierCurve = Spring.curve(trip);
    }
    NumberAnimation { id: run; easing.type: Easing.BezierSpline }
}
