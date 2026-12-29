import QtQuick
import qs

// How things move: a spring. Sent somewhere else on the way, it goes on with the speed it has. `Glide on x {}`
Behavior {
    id: root
    property real time: 0.22       // how soon it is there, in seconds
    property real shrink: time     // the same for a value that gets smaller, because what closes can be faster
    property real bounce: 0        // 0 never goes too far. What was thrown may, a little: 0.2
    property real push: 0          // the speed something was let go with, a second. It counts once
    property int wait: 0           // before it shrinks, in ms

    // The movement under way: how far it goes, how fast the spring swings, and with what speed it began
    property var trip: null
    function at(m: var, ms: real): var {
        const t = (ms - m.wait) / 1000;
        if (t <= 0) return [0, m.wait ? 0 : m.u];
        const z = 1 - m.bounce, e = Math.exp(-z * m.w * t);
        if (z >= 1) { const c = m.w - m.u; return [1 - (1 + c * t) * e, (m.w * (1 + c * t) - c) * e]; }
        const s = m.w * Math.sqrt(1 - z * z), k = (z * m.w - m.u) / s, sin = Math.sin(s * t), cos = Math.cos(s * t);
        return [1 - e * (cos + k * sin), e * (z * m.w * (cos + k * sin) - s * (k * cos - sin))];
    }
    // Qt follows a curve by itself, without a line of JavaScript for each picture. So the spring is drawn as one beforehand,
    // in 8 pieces: Qt has room for 10, and writes past the end of its list when there are more.
    onTargetValueChanged: {
        const is = targetProperty.name.split(".").reduce((o, n) => o[n], targetProperty.object), by = targetValue - is;
        const speed = push || (run.running && trip ? trip.by * at(trip, Date.now() - trip.start)[1] : 0);
        push = 0;
        if (!Theme.pace || !by) { trip = null; run.duration = 0; return; }
        const w = 2 * Math.PI / ((by < 0 ? shrink : time) * Theme.pace), u = speed / by;
        const m = { by, w, u, bounce, wait: by < 0 && !speed ? wait * Theme.pace : 0, start: Date.now() };
        const all = m.wait + 1000 * (9 / (1 - bounce) + Math.log(1 + Math.abs(u) / w)) / w, curve = [], n = 8;
        for (let i = 1, t = 0, [y, v] = at(m, 0); i <= n; i++) {
            const next = all * Math.pow(i / n, 1.6), [a, b] = i < n ? at(m, next) : [1, 0], third = (next - t) / 3;
            curve.push((t + third) / all, y + v * third / 1000, (next - third) / all, a - b * third / 1000, next / all, a);
            [t, y, v] = [next, a, b];
        }
        trip = m;
        run.duration = all;
        run.easing.bezierCurve = curve;
    }
    NumberAnimation { id: run; easing.type: Easing.BezierSpline }
}
