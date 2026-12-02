// X-Seti - Dec 2026 - Atmosphere: the wet glass surface
// Frost (the wallpaper blurred) with condensation on top, wiped clear wherever the channel
// canvas is painted (where running drops have been).
// Build: qsb --glsl "100es,120,150" --hlsl 50 --msl 12 -o glass.frag.qsb glass.frag
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float frostAmount;   // 0..1, 0 when there is no wallpaper to blur
    float mistAmount;    // 0..1
};

layout(binding = 1) uniform sampler2D frostTex;    // blurred wallpaper
layout(binding = 2) uniform sampler2D mistTex;     // tiny droplets
layout(binding = 3) uniform sampler2D channelTex;  // white where drops have wiped the glass

void main()
{
    float keep = 1.0 - clamp(texture(channelTex, qt_TexCoord0).a, 0.0, 1.0);
    vec4 f = texture(frostTex, qt_TexCoord0) * frostAmount;
    vec4 m = texture(mistTex, qt_TexCoord0) * mistAmount;
    vec4 c = m + f * (1.0 - m.a);                     // premultiplied: droplets over frost
    fragColor = c * keep * qt_Opacity;
}
