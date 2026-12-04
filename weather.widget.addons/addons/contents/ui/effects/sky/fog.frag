// X-Seti - Dec 2026 - Atmosphere: drifting fog.
// Layers of soft noise (sky/cloudnoise.png, its broad octave) at scales that don't line up,
// warped into each other so the fog rolls and curls instead of sliding, drifting with the wind and
// thicker towards the ground. Lit pale by day, a dim blue-grey at night (it doesn't glow).
// Build: qsb --glsl "100es,120,150" --hlsl 50 --msl 12 -o fog.frag.qsb fog.frag
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float aspect;       // width / height
    float time;         // seconds
    vec2 wind;          // drift direction and speed (screen units per 1000 s)
    float density;      // 0..1 (settings)
    float ground;       // 0..1: how much thicker it is low down
    vec4 tint;          // fog colour (pale by day, dim at night)
};

layout(binding = 1) uniform sampler2D noiseTex;

void main()
{
    vec2 uv = vec2(qt_TexCoord0.x * aspect, qt_TexCoord0.y);
    vec2 d = wind * time * 0.001;

    // a slow warp, then the fog itself at three scales, each drifting at its own pace
    vec2 w = texture(noiseTex, uv * 0.22 + d * 0.4 + vec2(0.31, 0.17)).rg - 0.5;
    float n = texture(noiseTex, uv * 0.30 + d + w * 0.35).r * 0.65
            + texture(noiseTex, uv * 0.62 - d * 1.6 + w * 0.55 + vec2(0.5, 0.2)).r * 0.35;

    // thicker near the ground, thinner up high
    float h = smoothstep(-0.1, 1.0, qt_TexCoord0.y);
    float low = mix(1.0, 0.45 + 0.75 * h, ground);

    float a = clamp((n - 0.32) * 1.4, 0.0, 1.0);
    a = a * a * (3.0 - 2.0 * a);
    a = (0.08 + 0.40 * a) * low * density;                // a light haze everywhere, banks over it
    a = min(a, 0.6) * qt_Opacity;
    fragColor = vec4(tint.rgb * a, a);                    // premultiplied
}
