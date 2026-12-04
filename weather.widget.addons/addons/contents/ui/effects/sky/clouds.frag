// X-Seti - Dec 2026 - Atmosphere: drifting clouds (and their shadows on the wallpaper)
// Build: qsb --glsl "100es,120,150" --hlsl 50 --msl 12 -o clouds.frag.qsb clouds.frag
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 drift1;        // how far each layer has drifted (texture units)
    vec2 drift2;
    float cover;        // 0 clear .. 1 overcast
    float aspect;       // width / height
    float shadow;       // 1: draw the clouds' shadow (dark, soft) instead of the clouds
    float strength;     // how dark the shadow / how opaque the clouds
    vec4 litColour;     // the sunny (or moonlit) tops
    vec4 shadeColour;   // the thick, shaded undersides
    vec2 sunDir;        // where the light comes from on screen (for the bright edges)
};

layout(binding = 1) uniform sampler2D noiseTex;   // sky/cloudnoise.png: three octaves in R, G, B, repeating

float density(vec2 uv)
{
    float n = texture(noiseTex, uv * 0.30 + drift1).r * 0.55
            + texture(noiseTex, uv * 0.75 + drift2).g * 0.30
            + texture(noiseTex, uv * 1.90 + drift2 * 2.0).b * 0.15;
    return n;
}

void main()
{
    vec2 uv = qt_TexCoord0 * vec2(aspect, 1.0);
    float n = density(uv);
    float edge = 1.0 - cover;
    float c = smoothstep(edge - 0.02, edge + 0.16, n);              // soft-edged clouds
    // fewer, flatter clouds low down (towards the horizon) - more sky near the top
    c *= mix(1.0, 0.55, smoothstep(0.35, 1.0, qt_TexCoord0.y) * (1.0 - cover));
    if (shadow > 0.5) {
        fragColor = vec4(0.0, 0.0, 0.03, 1.0) * c * strength * qt_Opacity;
        return;
    }
    // thicker parts are darker underneath (but never black); the side towards the light is
    // brighter - a smooth blend from the broad octaves only (a hard test made blocky speckles)
    float thick = smoothstep(edge, 1.0, n);
    float nb = texture(noiseTex, uv * 0.30 + drift1).r * 0.65 + texture(noiseTex, uv * 0.75 + drift2).g * 0.35;
    vec2 us = uv - sunDir * 0.05;
    float nbs = texture(noiseTex, us * 0.30 + drift1).r * 0.65 + texture(noiseTex, us * 0.75 + drift2).g * 0.35;
    float lit = smoothstep(-0.04, 0.04, nb - nbs);          // 1 on the side facing the light
    vec3 col = mix(litColour.rgb, shadeColour.rgb, thick * 0.7);
    col = mix(col, litColour.rgb * 1.08, lit * 0.35 * (1.0 - thick));
    // the wallpaper still shows through: thinner cloud is see-through, and even overcast isn't a solid sheet
    float a = c * strength * mix(0.55, 1.0, thick) * (1.0 - 0.3 * smoothstep(0.6, 1.0, cover));
    fragColor = vec4(col * a, a) * qt_Opacity;
}
