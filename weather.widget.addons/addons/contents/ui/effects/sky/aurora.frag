// X-Seti - Dec 2026 - Atmosphere: aurora - folding green curtains with violet tops, low in the
// sky and rising with the storm's strength
// Build: qsb --glsl "100es,120,150" --hlsl 50 --msl 12 -o aurora.frag.qsb aurora.frag
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;         // seconds
    float strength;     // 0..1
    float aspect;
};

layout(binding = 1) uniform sampler2D noiseTex;   // sky/cloudnoise.png

void main()
{
    vec2 uv = qt_TexCoord0;
    float x = uv.x * aspect;
    // the curtain's lower edge waves and folds slowly; stronger storms reach higher up the screen
    float fold = texture(noiseTex, vec2(x * 0.35 + time * 0.004, time * 0.002)).r - 0.5;
    float base = 0.34 + 0.14 * strength + 0.07 * sin(x * 2.6 + time * 0.05) + 0.045 * sin(x * 5.3 - time * 0.08)
               + fold * 0.38;
    float d = uv.y - base;                                        // < 0 above the edge
    float rays = 0.45 + 0.55 * texture(noiseTex, vec2(x * 2.2 + fold * 0.6 + time * 0.012, 0.37)).g;
    rays *= 0.7 + 0.3 * texture(noiseTex, vec2(x * 6.0 - time * 0.03, 0.71)).b;
    float height = 0.22 + 0.25 * strength;
    float body = d < 0.0 ? smoothstep(-height, 0.0, d) : exp(-d * d * 900.0);
    float bright = 0.35 + 0.65 * smoothstep(0.3, 0.7, texture(noiseTex, vec2(x * 0.22 - time * 0.003, 0.55)).r);
    float I = body * rays * bright * strength;
    vec3 green = vec3(0.25, 1.0, 0.55), violet = vec3(0.65, 0.25, 0.85);
    vec3 col = mix(green, violet, clamp(-d / height, 0.0, 1.0) * 0.8);
    float a = clamp(I * 0.7, 0.0, 0.62);
    fragColor = vec4(col * a, a) * qt_Opacity;
}
