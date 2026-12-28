#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float wide;
    float high;
    float cell;
    vec4 paper;
    vec4 color;
    float dark;     // 1 when the ink is the dark one
    float press;    // how firmly it is printed: 0 leaves the paper
};
layout(binding = 1) uniform sampler2D source;

// A picture printed in one ink: the more of it a place needs, the larger is its dot.
void main() {
    vec2 at = qt_TexCoord0 * vec2(wide, high), middle = (floor(at / cell) + 0.5) * cell;
    float light = pow(dot(texture(source, middle / vec2(wide, high)).rgb, vec3(0.3, 0.59, 0.11)), 0.75);
    float need = mix(light, 1.0 - light, dark);
    float ink = clamp(need * press * cell * 0.52 - distance(at, middle) + 0.5, 0.0, 1.0) * step(0.07, need * press);
    fragColor = vec4(mix(paper.rgb, color.rgb, ink), 1.0) * qt_Opacity;
}
