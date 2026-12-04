// X-Seti - Dec 2026 - Atmosphere: soft sun rays (crepuscular / "god" rays) from where the sun is.
// Shafts come from smooth noise around the sun (no hard edges), stronger pointing down the screen,
// broken up along their length like light through haze, fading with distance. Pure added light:
// they brighten the wallpaper a little and never cover it. They drift and breathe slowly.
// Build: qsb --glsl "100es,120,150" --hlsl 50 --msl 12 -o sunrays.frag.qsb sunrays.frag
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;          // item size (px)
    vec2 sun;           // the sun (px; may be off screen)
    float strength;     // 0..1
    float warm;         // 0 midday white .. 1 low sun, golden
    float time;         // seconds
};

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p)
{
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
               mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void main()
{
    vec2 p = qt_TexCoord0 * size;
    vec2 v = p - sun;
    float dist = length(v);
    vec2 dir = v / max(dist, 1.0);
    float diag = length(size);

    // shafts: noise on a circle round the sun (seamless all the way round), two scales, drifting
    float t = time * 0.015;
    float a1 = vnoise(dir * 3.5 + vec2(t, -t * 0.7));
    float a2 = vnoise(dir * 8.0 + vec2(-t * 1.3, t));
    float rays = pow(clamp(a1 * 0.7 + a2 * 0.3, 0.0, 1.0), 2.0) * 1.8;
    rays = 0.22 + 0.78 * rays;                       // a soft haze under the shafts, never hard dark gaps

    // broken up along their length, like light through haze
    float haze = 0.6 + 0.4 * vnoise(vec2(dist / diag * 6.0 - time * 0.03, (dir.x + dir.y) * 3.0));

    // stronger pointing down the screen, gone above the sun
    float down = smoothstep(-0.35, 0.6, dir.y);

    // fade in just outside the sun (its glow is drawn separately) and out with distance
    float r = dist / diag;
    float fall = smoothstep(0.02, 0.12, r) * exp(-r * 1.8);

    vec3 col = mix(vec3(1.0, 0.97, 0.90), vec3(1.0, 0.80, 0.52), warm);
    float i = rays * haze * down * fall * strength * qt_Opacity * 0.26;
    fragColor = vec4(col * i, 0.0);           // premultiplied, alpha 0: added light only
}
