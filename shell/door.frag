#version 440
// A picture with a doorway in it: see-through inside, a line of light along its edge.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float radius;
    float covered;   // 1 with a picture, 0 with only a colour
    vec2 size;
    vec4 hole;       // x, y, width, height
    vec4 cover;
} u;
layout(binding = 1) uniform sampler2D picture;

void main() {
    vec2 q = abs(qt_TexCoord0 * u.size - u.hole.xy - 0.5 * u.hole.zw) - 0.5 * u.hole.zw + u.radius;
    float d = min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - u.radius;
    float outside = clamp(0.5 + d / max(fwidth(d), 1e-4), 0.0, 1.0);
    vec3 wall = mix(u.cover.rgb, texture(picture, qt_TexCoord0).rgb, u.covered);
    wall += 0.45 * smoothstep(2.0, 0.0, d);
    fragColor = vec4(wall, 1.0) * outside * u.qt_Opacity;
}
