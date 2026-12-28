#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;     // from nothing to all of the picture
    float wide;
    float high;
    float cell;         // from one dot to the next
};
layout(binding = 1) uniform sampler2D source;

// Dots grow until they touch, from the middle of the screen outward, and through them comes the new picture.
void main() {
    vec2 at = qt_TexCoord0 * vec2(wide, high), middle = (floor(at / cell) + 0.5) * cell;
    float far = distance(middle, vec2(wide, high) / 2.0) / length(vec2(wide, high) / 2.0);
    float chance = fract(sin(dot(floor(at / cell), vec2(12.9898, 78.233))) * 43758.5453);
    float grown = smoothstep(0.0, 1.0, clamp((progress * 1.7 - far - chance * 0.2) / 0.5, 0.0, 1.0));
    float alpha = clamp(grown * cell * 0.75 - distance(at, middle) + 0.5, 0.0, 1.0) * step(0.001, grown);
    fragColor = texture(source, qt_TexCoord0) * alpha * qt_Opacity;
}
