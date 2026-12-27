#version 300 es
// Blues are hard to see
precision highp float;
in vec2 v_texcoord;
uniform sampler2D tex;
layout(location = 0) out vec4 fragColor;
void main() {
    vec4 p = texture(tex, v_texcoord);
    vec3 c = p.rgb;
    // What this eye cannot tell apart is moved into colors it can (Daltonize).
    vec3 lms = mat3(17.8824, 3.45565, 0.0299566, 43.5161, 27.1554, 0.184309, 4.11935, 3.86714, 1.46709) * c;
    lms = vec3(lms.x, lms.y, -0.395913 * lms.x + 0.801109 * lms.y);
    vec3 seen = mat3(0.0809444479, -0.0102485335, -0.000365296938, -0.130504409, 0.0540193266, -0.00412161469, 0.116721066, -0.113614708, 0.693511405) * lms;
    vec3 lost = c - seen;
    c += vec3(0.0, lost.r * 0.7 + lost.g, lost.r * 0.7 + lost.b);
    fragColor = vec4(clamp(c, 0.0, 1.0), p.a);
}
