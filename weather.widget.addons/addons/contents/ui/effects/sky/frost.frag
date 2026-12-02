// X-Seti - Dec 2026 - Atmosphere: frost creeping in from the screen edges and corners
// Build: qsb --glsl "100es,120,150" --hlsl 50 --msl 12 -o frost.frag.qsb frost.frag
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;     // 0 no frost .. 1 frosted well into the screen
    float aspect;       // width / height
};

layout(binding = 1) uniform sampler2D frostTex;   // sky/frost.png, repeating
layout(binding = 2) uniform sampler2D noiseTex;   // sky/fog.png, repeating

void main()
{
    vec2 uv = qt_TexCoord0;
    // distance to the nearest edge, in screen heights; corners get a head start
    vec2 e = vec2(min(uv.x, 1.0 - uv.x) * aspect, min(uv.y, 1.0 - uv.y));
    float d = min(min(e.x, e.y), length(e) * 0.72);
    float n = texture(noiseTex, uv * vec2(aspect, 1.0) * 0.7).a;
    float front = progress * 0.22 + (n - 0.5) * 0.09;
    float cover = smoothstep(0.0, 0.05, front - d);
    vec4 f = texture(frostTex, uv * vec2(aspect, 1.0) * 0.55) * 0.8;
    // thicker (whiter) frost nearer the edge
    float thick = clamp((front - d) / 0.08, 0.0, 1.0);
    vec4 c = f * (0.55 + 0.45 * thick) + vec4(0.86, 0.92, 1.0, 1.0) * 0.10 * thick;
    fragColor = c * cover * qt_Opacity;
}
