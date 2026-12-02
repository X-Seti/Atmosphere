// X-Seti - Dec 2026 - Atmosphere: one raindrop on the glass as a lens
// Shows the wallpaper behind the drop upside down and shrunk (a wide-angle lens), darkened
// towards the rim. The drop's look on top (rim, glint) comes from drop-N.png.
// Build: qsb --glsl "100es,120,150" --hlsl 50 --msl 12 -o droplens.frag.qsb droplens.frag
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 rect;      // this drop on screen, in screen uv: x, y, width, height
    float reach;    // how far round the drop it looks, in drop radii (wider = more shrunk)
    float dark;     // rim darkening 0..1
};

layout(binding = 1) uniform sampler2D wall;   // the wallpaper as it fills the screen
layout(binding = 2) uniform sampler2D lens;   // lens-N.png

void main()
{
    vec4 l = texture(lens, qt_TexCoord0);
    float a = l.a;
    if (a < 0.004) {
        fragColor = vec4(0.0);
        return;
    }
    vec3 m = l.rgb / max(a, 0.0001);              // textures arrive premultiplied
    vec2 dir = m.rg * 2.0 - 1.0;
    vec2 centre = rect.xy + rect.zw * 0.5;
    vec2 suv = clamp(centre + dir * rect.zw * 0.5 * reach, vec2(0.001), vec2(0.999));
    vec3 c = texture(wall, suv).rgb;
    c *= 1.0 - dark * m.b;
    c = mix(c, vec3(1.0), 0.04);                  // a touch of the glass's own sheen
    fragColor = vec4(c, 1.0) * a * qt_Opacity;
}
