// X-Seti - Dec 2026 - Atmosphere: rainbow, drawn the way games do it - the colour comes from the
// angle between each pixel and the point opposite the sun (primary bow at 40.6-42.4 degrees, the
// fainter reversed secondary at 50-53.5), with soft spectral bands, pastel supernumerary bands just
// inside the primary, the brighter sky inside the bow and Alexander's dark band between the bows.
// Brightness varies along the arc with the rain curtain (noise), and it fades out low on the screen.
// Build: qsb --glsl "100es,120,150" --hlsl 50 --msl 12 -o rainbow.frag.qsb rainbow.frag
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;          // item size (px)
    vec2 centre;        // the point opposite the sun (px; usually below the horizon)
    float degPx;        // pixels per degree of sky
    float bandScale;    // 1: natural width; 2: twice as wide (settings)
    float strength;     // 0..1
    float fadeFrom;     // px down the screen where the fade-out starts
    float time;         // seconds, for the slow drift of the rain curtain
};

layout(binding = 1) uniform sampler2D noiseTex;   // sky/cloudnoise.png

// 0 violet .. 1 red: a smooth, slightly milky spectrum (real rainbows aren't pure colours) that is
// brightest through the yellow and green and dims into the violet
vec3 spectrum(float t)
{
    float h = (1.0 - t) * 0.76;                                      // hue: 0 red .. 0.76 violet
    vec3 rgb = clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
    rgb = rgb * rgb * (3.0 - 2.0 * rgb);                             // softer steps between hues
    vec3 c = mix(vec3(1.0), rgb, 0.78);                              // a little white in it
    float lum = 0.55 + 0.45 * exp(-pow((t - 0.62) / 0.30, 2.0));     // brightest in the yellow
    return c * lum * (0.55 + 0.45 * smoothstep(0.0, 0.25, t));       // violet fainter
}

// a band from inner to outer (degrees): the colour, faded in and out softly at its edges
vec3 bow(float d, float inner, float outer, bool reversed)
{
    float t = (d - inner) / (outer - inner);
    if (t < -0.35 || t > 1.35) return vec3(0.0);
    float env = smoothstep(-0.35, 0.15, t) * (1.0 - smoothstep(0.85, 1.35, t));
    return spectrum(clamp(reversed ? 1.0 - t : t, 0.0, 1.0)) * env;
}

void main()
{
    vec2 p = qt_TexCoord0 * size;
    vec2 v = p - centre;
    float d = length(v) / degPx;                     // degrees from the point opposite the sun
    float s = bandScale;

    // the primary bow (red outside), centred on 41.5 degrees
    float pIn = 41.5 - 1.25 * s, pOut = 41.5 + 1.25 * s;
    vec3 col = bow(d, pIn, pOut, false);

    // supernumerary bands: faint pinks and greens just inside the primary, getting fainter
    float sup = d < pIn ? (pIn - d) / (0.55 * s) : -1.0;
    if (sup > 0.0 && sup < 3.0) {
        float k = 0.5 + 0.5 * cos(sup * 6.2832);
        col += mix(vec3(0.55, 0.85, 0.55), vec3(0.95, 0.55, 0.75), k) * 0.22 * (1.0 - sup / 3.0)
               * smoothstep(0.0, 0.3, sup);
    }

    // the secondary bow: wider, fainter, colours reversed (red inside)
    float sIn = 51.75 - 2.0 * s, sOut = 51.75 + 2.0 * s;
    col += bow(d, sIn, sOut, true) * 0.32;

    // the sky inside the primary is brighter; between the bows (Alexander's band) it's darker
    float inside = (1.0 - smoothstep(pIn - 0.6 * s, pIn + 0.3, d)) * smoothstep(8.0, 40.0, d);
    col += vec3(1.0, 0.98, 0.95) * 0.10 * inside;
    float dark = smoothstep(pOut, pOut + 1.0, d) * (1.0 - smoothstep(sIn - 1.0, sIn, d)) * 0.10;

    // patchy along the arc, where the rain is heavier (slowly drifting)
    float ang = atan(v.y, v.x);
    float n = texture(noiseTex, vec2(ang * 0.35 + time * 0.004, 0.37)).r;
    float arc = 0.45 + 0.75 * smoothstep(0.25, 0.75, n);

    // fade out low on the screen (no hard edge where it meets the ground)
    float fade = 1.0 - smoothstep(fadeFrom, size.y, p.y);

    float a = strength * fade * qt_Opacity;
    vec3 light = col * arc * a;
    float darkA = dark * a;
    // premultiplied: add the light, and darken a little between the bows
    fragColor = vec4(light, clamp(darkA, 0.0, 1.0));
}
