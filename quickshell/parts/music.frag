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
    vec4 one;       // how tall each column is: five of them in a number, four bits each
    vec4 two;
    vec4 three;
    vec4 color;
    vec4 last;      // the top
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
    float group = floor(cell.x / 5.0), part = floor(group / 4.0), at = group - part * 4.0;
    vec4 four = part < 0.5 ? one : part < 1.5 ? two : three;
    float five = at < 0.5 ? four.x : at < 1.5 ? four.y : at < 2.5 ? four.z : four.w;
    float tall = mod(floor(five / exp2(4.0 * mod(cell.x, 5.0))), 16.0), up = rows - cell.y;
    fragColor = (up > tall + 0.5 ? off : up > tall - 0.5 ? last : color) * alpha * qt_Opacity;
}
