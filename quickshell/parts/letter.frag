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
    float upper;    // the first four rows, five dots each, as one number
    float lower;    // the last three
    vec4 color;
    vec4 off;
    float upperWas; // the letter from before, which rolls out at the top
    float lowerWas;
    float roll;     // from 0, only the old one, to 1
};

// How much of this pixel the dot of its cell covers. `cell` is the column and the row.
float cover(vec2 at, out vec2 cell) {
    cell = floor(at / pitch);
    vec2 middle = cell * pitch + floor((pitch - wide) / 2.0) + wide / 2.0;
    return clamp((wide / 2.0 - distance(at, middle)) / fwidth(qt_TexCoord0.x * columns * pitch) + 0.5, 0.0, 1.0);
}
float lit(vec2 cell, float high, float low) {
    float at = cell.y * columns + cell.x, split = 4.0 * columns;
    float bit = at < split ? floor(high / exp2(split - 1.0 - at)) : floor(low / exp2(split + 3.0 * columns - 1.0 - at));
    return mod(bit, 2.0) > 0.5 ? 1.0 : 0.0;
}

void main() {
    vec2 at = qt_TexCoord0 * vec2(columns, rows) * pitch, cell;
    float alpha = cover(at, cell);
    if (roll >= 1.0) { fragColor = (lit(cell, upper, lower) > 0.5 ? color : off) * alpha * qt_Opacity; return; }
    // Both letters are one strip, with an empty row between them. The dots that are off stay where they are.
    vec2 spot;
    float over = cover(at + vec2(0.0, roll * (rows + 1.0) * pitch), spot);
    float on = spot.y < rows ? lit(spot, upperWas, lowerWas) : spot.y > rows ? lit(spot - vec2(0.0, rows + 1.0), upper, lower) : 0.0;
    fragColor = mix(off * alpha, color, on * over) * qt_Opacity;
}
