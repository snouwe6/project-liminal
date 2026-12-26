#version 440
// Glass over the wallpaper. Clear, its middle is a clean pane: what lies behind stays sharp.
// Frosted, only light and colour come through.
// Towards the rim it curves like a lens and bends the picture, and light from above runs
// along the edge. Mirroring at the screen's edge, the smaller picture where the rim squeezes
// it, and holding back only the light that text needs are learned from iNiR (GPL-3).
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float radius;
    float rim;       // how far in from the edge the glass is curved
    float bend;      // how far the edge throws the picture
    float shine;     // the light on the edge
    float hold;      // the brightest the pane may be on average, so that white text stays readable
    float calm;      // 1 where a window can lie behind: its writing steps back under ours
    float lip;       // this much at the screen's upper edge shows the notch itself: mirrored away
    float frost;     // how far frosted glass scatters what is behind it; 0 is clear
    vec2 size;       // of the pane
    vec2 place;      // of the pane on the screen
    vec2 screen;
    vec2 picture_;   // the wallpaper's own size
    vec4 tint;
} u;
layout(binding = 1) uniform sampler2D wallpaper;

// Distance to the edge of the pane, negative inside.
float edge(vec2 p) {
    vec2 q = abs(p) - 0.5 * u.size + u.radius;
    return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - u.radius;
}

// The wallpaper fills the screen and is cropped, as wallpaper/Content.qml shows it.
vec2 onPicture(vec2 at) {
    float y = u.place.y + at.y;
    if (y < u.lip) at.y += 2.0 * (u.lip - y);
    vec2 shown = u.picture_ * max(u.screen.x / u.picture_.x, u.screen.y / u.picture_.y);
    vec2 uv = (u.place + at - 0.5 * u.screen) / shown + 0.5;
    return 1.0 - abs(1.0 - mod(uv, 2.0));
}

// Sixteen looks around the point, evenly spread, each already a little soft.
vec3 scattered(vec2 at) {
    vec3 sum = vec3(0.0);
    for (int i = 0; i < 16; i++) {
        float turn = 2.39996 * float(i), far = u.frost * sqrt((float(i) + 0.5) / 16.0);
        sum += textureLod(wallpaper, onPicture(at + far * vec2(cos(turn), sin(turn))), 3.5).rgb;
    }
    return sum / 16.0;
}

void main() {
    vec2 at = qt_TexCoord0 * u.size, p = at - 0.5 * u.size;
    float d = edge(p), pixel = max(fwidth(d), 1e-4);
    float inside = clamp(0.5 - d / pixel, 0.0, 1.0);
    if (inside == 0.0) { fragColor = vec4(0.0); return; }

    vec2 outward = normalize(vec2(edge(p + vec2(0.5, 0.0)) - edge(p - vec2(0.5, 0.0)),
                                  edge(p + vec2(0.0, 0.5)) - edge(p - vec2(0.0, 0.5))) + 1e-6);
    float curve = 1.0 - clamp(-d / u.rim, 0.0, 1.0);
    vec2 thrown = -outward * u.bend * curve * curve * curve;

    // Red bends a little less than blue: the fine colours at the edge of real glass.
    float small = 2.5 * curve;
    vec3 seen = vec3(textureLod(wallpaper, onPicture(at + thrown * 0.94), small).r,
                     textureLod(wallpaper, onPicture(at + thrown), small).g,
                     textureLod(wallpaper, onPicture(at + thrown * 1.06), small).b);

    if (u.frost > 0.0) seen = scattered(at + thrown);

    // Over a bright place the pane takes away light, evenly and only as much as text needs.
    vec3 average = textureLod(wallpaper, onPicture(at), 5.5).rgb;
    float around = dot(average, vec3(0.2126, 0.7152, 0.0722));
    // Writing is strong contrast in a small space. Only that is held down, to a faint trace;
    // the soft tones of a picture are weaker than the limit and stay as sharp as they were.
    vec3 near = textureLod(wallpaper, onPicture(at), 4.0).rgb, detail = seen - near;
    float strength = max(max(abs(detail.r), abs(detail.g)), abs(detail.b));
    seen = mix(seen, mix(near, average, 0.5) + detail * (0.045 / (0.045 + strength)), u.frost > 0.0 ? 0.0 : u.calm * (1.0 - curve * curve));
    seen *= mix(min(1.0, u.hold / max(around, 1e-3)), 1.0, 0.35 * curve * curve);
    seen = mix(seen, u.tint.rgb, u.tint.a);

    // Light from above left on the edge, and what came through on the opposite side.
    float facing = dot(outward, normalize(vec2(-0.45, -1.0)));
    float line = smoothstep(-1.8, -0.2, d) * (0.25 + 0.75 * pow(abs(facing), 1.5) * (facing > 0.0 ? 1.0 : 0.55));
    float glow = pow(curve, 5.0) * max(facing, 0.0) * 0.35;
    seen += (line * 0.55 + glow) * u.shine;

    fragColor = vec4(seen, 1.0) * inside * u.qt_Opacity;
}
