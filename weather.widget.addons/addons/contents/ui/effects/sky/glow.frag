// X-Seti - Dec 2026 - Atmosphere: a soft glow for the sun and the moon's halo.
// A bright core, a halo that falls away smoothly (and is gone before the edge of its square, so it is
// never clipped), and optionally the faint coloured ring (a corona) seen round the moon through thin
// cloud. Pure added light, so it brightens whatever is behind it and never covers it.
// Build: qsb --glsl "100es,120,150" --hlsl 50 --msl 12 -o glow.frag.qsb glow.frag
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 tint;          // glow colour
    float core;         // size of the bright core (fraction of the radius)
    float coreI;        // its brightness
    float haloI;        // the halo's brightness
    float haloK;        // how quickly the halo falls away (bigger: tighter)
    float ring;         // 0..1: the coloured corona ring (thin cloud)
    float ringR;        // its radius (fraction)
};

void main()
{
    float d = length(qt_TexCoord0 - vec2(0.5)) * 2.0;      // 0 at the centre .. 1 at the edge
    float edge = 1.0 - smoothstep(0.7, 1.0, d);

    float i = coreI * exp(-pow(d / max(core, 0.001), 2.0))
            + haloI * exp(-d * haloK) * edge;
    vec3 col = tint.rgb * i;

    if (ring > 0.0) {
        // blue-white inside, a warm brownish-red rim outside, as in a real corona
        float t = (d - ringR * 0.75) / (ringR * 0.5);
        float band = exp(-pow((t - 0.5) / 0.2, 2.0));
        vec3 rc = mix(vec3(0.75, 0.85, 1.0), vec3(1.0, 0.62, 0.45), clamp(t, 0.0, 1.0));
        col += rc * band * ring * 0.09 * edge;
    }
    fragColor = vec4(col * qt_Opacity, 0.0);               // premultiplied, alpha 0: added light only
}
