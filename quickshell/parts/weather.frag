#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float wide;
    float high;
    float time;     // in seconds
    float snow;     // 1 for snow, 0 for rain
    float heavy;    // how much of it, from 0 to 1
    vec4 color;
};
float chance(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

// One layer: a board that slides down, with at most one flake or drop in each field. Where it is follows from the time alone.
float layer(vec2 at, float field, float speed, float size, float lean, float seed) {
    at.x += at.y * lean;
    float column = floor(at.x / field);
    float fall = at.y - time * speed * (0.8 + 0.4 * chance(vec2(column, seed)));
    float tall = field * (snow > 0.5 ? 1.0 : 2.6), row = floor(fall / tall);
    vec2 cell = vec2(column, row + seed * 17.0);
    if (chance(cell) > heavy) return 0.0;
    vec2 in_field = vec2(at.x - column * field, fall - row * tall);
    float sway = snow > 0.5 ? sin(time * 0.9 + chance(cell + 3.1) * 6.28) * field * 0.12 : 0.0;
    vec2 middle = vec2(field * (0.25 + 0.5 * chance(cell + 1.7)) + sway, tall * 0.5);
    if (snow > 0.5) return clamp(size - distance(in_field, middle) + 0.5, 0.0, 1.0);
    // A drop is four dots, one above the other, each fainter.
    float up = middle.y - in_field.y, dot_ = floor(up / (size * 2.6) + 0.5);
    if (dot_ < 0.0 || dot_ > 3.0) return 0.0;
    return clamp(size - distance(in_field, vec2(middle.x, middle.y - dot_ * size * 2.6)) + 0.5, 0.0, 1.0) * (1.0 - dot_ * 0.24);
}

void main() {
    vec2 at = qt_TexCoord0 * vec2(wide, high);
    float v = snow > 0.5
        ? layer(at, 46.0, 34.0, 1.3, 0.05, 1.0) * 0.4 + layer(at, 82.0, 58.0, 2.1, 0.09, 2.0) * 0.6 + layer(at, 150.0, 92.0, 3.2, 0.12, 3.0) * 0.85
        : layer(at, 40.0, 620.0, 0.9, 0.06, 1.0) * 0.35 + layer(at, 78.0, 860.0, 1.3, 0.08, 2.0) * 0.6;
    fragColor = color * min(v, 1.0) * qt_Opacity;
}
