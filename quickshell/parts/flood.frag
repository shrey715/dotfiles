#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float wide;
    float high;
    float corner;
    float fromX;
    float fromY;
    float reach;        // how far the new color has come
    float cell;         // from one dot to the next
    vec4 was;
};

// The color from before, over the new one. Holes grow in it, dot by dot, from where it was pressed.
void main() {
    vec2 whole = vec2(wide, high), at = qt_TexCoord0 * whole, middle = (floor(at / cell) + 0.5) * cell;
    vec2 off = abs(at - whole / 2.0) - whole / 2.0 + corner;
    float inside = clamp(0.5 - (length(max(off, 0.0)) + min(max(off.x, off.y), 0.0) - corner) + 0.5, 0.0, 1.0);
    float grown = clamp((reach - distance(middle, vec2(fromX, fromY))) / (cell * 5.0), 0.0, 1.0);
    float hole = clamp(grown * cell * 0.75 - distance(at, middle) + 0.5, 0.0, 1.0) * step(0.001, grown);
    fragColor = was * inside * (1.0 - hole) * qt_Opacity;
}
