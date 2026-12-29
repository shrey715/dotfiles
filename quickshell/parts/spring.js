.pragma library
// A spring `m`: { w: how fast it swings, u: the speed it begins with, bounce, wait: ms before it starts }

// Where it is after so many ms, from 0 to 1, and how fast
function at(m, ms) {
    const t = (ms - m.wait) / 1000;
    if (t <= 0) return [0, m.wait ? 0 : m.u];
    const z = 1 - m.bounce, e = Math.exp(-z * m.w * t);
    if (z >= 1) { const c = m.w - m.u; return [1 - (1 + c * t) * e, (m.w * (1 + c * t) - c) * e]; }
    const s = m.w * Math.sqrt(1 - z * z), k = (z * m.w - m.u) / s, sin = Math.sin(s * t), cos = Math.cos(s * t);
    return [1 - e * (cos + k * sin), e * (z * m.w * (cos + k * sin) - s * (k * cos - sin))];
}
// When it has come to rest
function length(m) { return m.wait + 1000 * (9 / (1 - m.bounce) + Math.log(1 + Math.abs(m.u) / m.w)) / m.w; }
// As a curve that Qt follows by itself, without a line of JavaScript for each picture. It has 8 pieces: Qt has room for 10,
// and writes past the end of its list when there are more.
function curve(m) {
    const all = length(m), out = [], n = 8;
    let t = 0, [y, v] = at(m, 0);
    for (let i = 1; i <= n; i++) {
        const next = all * Math.pow(i / n, 1.6), [a, b] = i < n ? at(m, next) : [1, 0], third = (next - t) / 3;
        out.push((t + third) / all, y + v * third / 1000, (next - third) / all, a - b * third / 1000, next / all, a);
        [t, y, v] = [next, a, b];
    }
    return out;
}
