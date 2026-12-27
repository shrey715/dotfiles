#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float cells;
    float wide;
    vec2 from;      // the part of the picture, 0 to 1
    vec2 part;
};
layout(binding = 1) uniform sampler2D source;

// A few pixels of a picture, each as a dot in its own color, cut round.
void main() {
    vec2 cell = floor(qt_TexCoord0 * cells), middle = (cell + 0.5) / cells;
    float alpha = clamp((0.44 - distance(qt_TexCoord0 * cells, cell + 0.5)) * wide / cells + 0.5, 0.0, 1.0);
    if (distance(middle, vec2(0.5)) * 2.0 > 1.0) alpha = 0.0;
    fragColor = vec4(texture(source, from + middle * part).rgb, 1.0) * alpha * qt_Opacity;
}
