#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float cells;    // dots across
    float wide;     // in pixels
    float spin;     // of the picture under the dots, in turns
    float circle;   // 1 cuts it round
    vec4 color;
    vec4 off;
    float sharp;    // 1 for a drawing: a dot is there or not
};
layout(binding = 1) uniform sampler2D source;

// A picture as dots of one size. How light the picture is there is how bright the dot is.
void main() {
    vec2 cell = floor(qt_TexCoord0 * cells), middle = (cell + 0.5) / cells;
    float reach = distance(middle, vec2(0.5)) * 2.0;
    float alpha = clamp((0.38 - distance(qt_TexCoord0 * cells, cell + 0.5)) * wide / cells + 0.5, 0.0, 1.0);
    if (circle > 0.5 && reach > 1.0 - 0.6 / cells) alpha = 0.0;
    float turn = spin * 6.2831853;
    vec2 at = mat2(cos(turn), -sin(turn), sin(turn), cos(turn)) * (middle - 0.5) * (circle > 0.5 ? 0.98 : 1.0) + 0.5;
    vec3 seen = texture(source, clamp(at, 0.0, 1.0)).rgb;
    float light = pow(clamp(dot(seen, vec3(0.3, 0.59, 0.11)) * 1.35, 0.0, 1.0), 0.9);
    if (sharp > 0.5) light = step(0.42, light);
    fragColor = mix(off, color, light) * alpha * qt_Opacity;
}
