#version 440
layout(location = 0) in vec2 at;
layout(location = 1) in vec2 size;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float part;
    float fresh;
    float gone;
    float rim;
    float here;
    vec2 round;
    vec4 from;
    vec4 to;
    vec4 edge;
};
layout(binding = 1) uniform sampler2D before;
layout(binding = 2) uniform sampler2D after;

// How much of a pixel lies in a box with round corners, `inset` further in
float inside(float inset, float r) {
    vec2 half_ = size / 2.0 - inset;
    r = clamp(r, 0.0, min(half_.x, half_.y));
    vec2 q = abs(at * size - size / 2.0) - half_ + r;
    return clamp(0.5 - (length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r), 0.0, 1.0);
}
void main() {
    float r = mix(round.x, round.y, part), line = rim * min(1.0, size.x / 200.0);
    vec2 uv = (at * size - line) / max(size - 2.0 * line, vec2(1.0));
    vec4 picture = mix(texture(before, uv), texture(after, uv), fresh);
    vec4 c = mix(edge, picture, inside(line, r)) * inside(0.0, r + line);
    fragColor = c * here * (1.0 - gone * smoothstep(0.6, 1.0, part)) * qt_Opacity;
}
