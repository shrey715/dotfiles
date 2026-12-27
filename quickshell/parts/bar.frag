#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float columns;
    float rows;
    float pitch;
    float wide;     // of a dot. (`dot` is a word of GLSL)
    float lit;      // columns that are on, from the left
    vec4 color;
    vec4 last;      // the front edge
    vec4 off;
};

// How much of this pixel the dot of its cell covers. `cell` is the column and the row.
float cover(out vec2 cell) {
    vec2 at = qt_TexCoord0 * vec2(columns, rows) * pitch;
    cell = floor(at / pitch);
    vec2 middle = cell * pitch + floor((pitch - wide) / 2.0) + wide / 2.0;
    return clamp((wide / 2.0 - distance(at, middle)) / fwidth(at.x) + 0.5, 0.0, 1.0);
}

void main() {
    vec2 cell;
    float alpha = cover(cell);
    fragColor = (cell.x > lit - 0.5 ? off : cell.x > lit - 1.5 ? last : color) * alpha * qt_Opacity;
}
