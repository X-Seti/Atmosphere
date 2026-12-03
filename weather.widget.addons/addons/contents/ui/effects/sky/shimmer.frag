// X-Seti - Dec 2026 - Atmosphere: heat shimmer - the wallpaper wavers low down on hot days
// Build: qsb --glsl "100es,120,150" --hlsl 50 --msl 12 -o shimmer.frag.qsb shimmer.frag
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;         // seconds
    float amount;       // 0..1
    float band;         // how much of the screen, from the bottom, shimmers (0..1)
};

layout(binding = 1) uniform sampler2D source;     // the wallpaper

void main()
{
    vec2 uv = qt_TexCoord0;
    float k = smoothstep(1.0 - band, 1.0, uv.y) * amount;           // strongest at the bottom
    float wob = sin(uv.y * 140.0 + time * 5.0) * 0.6 + sin(uv.y * 63.0 - time * 3.1 + uv.x * 9.0) * 0.4;
    vec2 off = vec2(wob * 0.0022, sin(uv.x * 40.0 + time * 2.3) * 0.0012) * k;
    vec4 c = texture(source, uv + off);
    fragColor = c * qt_Opacity * step(0.001, k);
}
