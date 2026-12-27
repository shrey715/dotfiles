#version 300 es
// Light becomes dark
precision highp float;
in vec2 v_texcoord;
uniform sampler2D tex;
layout(location = 0) out vec4 fragColor;
void main() {
    vec4 p = texture(tex, v_texcoord);
    vec3 c = p.rgb;
    c = 1.0 - c;
    fragColor = vec4(clamp(c, 0.0, 1.0), p.a);
}
