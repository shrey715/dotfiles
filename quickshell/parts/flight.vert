#version 440
// A frame between two places. `part` goes from the first to the second.
layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;
layout(location = 0) out vec2 at;
layout(location = 1) out vec2 size;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float part;
    float fresh;    // how much of the new picture
    float gone;     // 1: it fades at the end
    float rim;      // the border around it
    float here;     // 0 until there is a picture
    vec2 round;
    vec4 from;
    vec4 to;
    vec4 edge;
};
void main() {
    vec4 box = mix(from, to, part);
    at = qt_MultiTexCoord0;
    size = box.zw;
    gl_Position = qt_Matrix * vec4(box.xy + at * box.zw, 0.0, 1.0);
}
