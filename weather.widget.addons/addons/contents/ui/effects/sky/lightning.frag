// X-Seti - Dec 2026 - Atmosphere: lightning.
// A jagged bolt from the cloud base (fractal zig-zag from a seed, so every strike is different) with
// a hot white core and a blue glow, a few thinner branches that fade as they go, and the flash: the
// sky lit up unevenly, as if from inside the clouds, brightest round where the bolt comes out.
// Added light only. Only drawn while a strike is happening.
// Build: qsb --glsl "100es,120,150" --hlsl 50 --msl 12 -o lightning.frag.qsb lightning.frag
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 size;          // px
    float seed;         // a new shape every strike
    float x0;           // where the bolt comes out of the cloud (0..1 across)
    float yEnd;         // how far down it reaches (0..1)
    float boltI;        // bolt brightness 0..1
    float flashI;       // sky flash brightness 0..1
};

layout(binding = 1) uniform sampler2D noiseTex;   // sky/cloudnoise.png

float hash(float n) { return fract(sin(n * 127.1 + seed * 311.7) * 43758.5453); }
// linear (not smooth) noise: sharp kinks, like a real bolt
float lnoise(float t) { float i = floor(t); return mix(hash(i), hash(i + 1.0), fract(t)) * 2.0 - 1.0; }
float jag(float t)
{
    return lnoise(t) * 0.55 + lnoise(t * 2.3 + 7.0) * 0.27 + lnoise(t * 5.1 + 3.0) * 0.12 + lnoise(t * 11.0 + 1.0) * 0.06;
}

// brightness at distance dx (px) from the bolt's line, for a bolt of width w
float stroke(float dx, float w)
{
    return exp(-pow(dx / w, 2.0)) * 1.6 + exp(-abs(dx) / (w * 7.0)) * 0.35;
}

void main()
{
    vec2 p = qt_TexCoord0 * size;
    float H = size.y;
    float y = p.y / H;                                   // 0 top .. 1 bottom
    float amp = H * 0.09;
    float light = 0.0;

    if (boltI > 0.001) {
        // the main bolt: x drifts with a fractal zig-zag as it comes down, fading out at its tip
        float xm = x0 * size.x + jag(y * 9.0) * amp + (hash(3.0) - 0.5) * amp * 2.0 * y;
        float along = smoothstep(yEnd + 0.03, yEnd - 0.08, y);
        light += stroke(p.x - xm, 1.6 + 1.2 * (1.0 - y)) * along;

        // up to three branches, splitting off part way down and veering to one side
        for (int k = 0; k < 3; k++) {
            float fk = float(k);
            if (hash(10.0 + fk) < 0.35) continue;
            float ys = yEnd * (0.18 + 0.22 * fk + 0.1 * hash(20.0 + fk));
            float len = yEnd * (0.18 + 0.25 * hash(30.0 + fk));
            if (y < ys || y > ys + len) continue;
            float xs = x0 * size.x + jag(ys * 9.0) * amp + (hash(3.0) - 0.5) * amp * 2.0 * ys;
            float side = hash(40.0 + fk) < 0.5 ? -1.0 : 1.0;
            float t = (y - ys) / len;
            float xb = xs + side * (y - ys) * H * (0.35 + 0.4 * hash(50.0 + fk)) + jag(y * 14.0 + fk * 5.0) * amp * 0.5;
            light += stroke(p.x - xb, 1.4 * (1.0 - 0.5 * t)) * (1.0 - t * 0.8) * 0.8;
        }
        light *= boltI;
    }

    // the flash: lights the sky unevenly (cloud texture), brightest up high and round the bolt
    float fl = 0.0;
    if (flashI > 0.001) {
        vec2 uv = vec2(p.x / H, y);
        float cloud = texture(noiseTex, uv * 0.6 + vec2(seed * 0.37, seed * 0.11)).r;
        float near = exp(-pow((p.x - x0 * size.x) / (size.x * 0.35), 2.0));
        fl = flashI * (0.10 + 0.55 * smoothstep(0.25, 0.75, cloud) * (0.35 + 0.65 * near)) * (1.15 - 0.8 * y);
    }

    vec3 col = vec3(0.88, 0.92, 1.0) * fl + mix(vec3(0.62, 0.72, 1.0), vec3(1.0), clamp(light - 0.6, 0.0, 1.0)) * light;
    fragColor = vec4(col * qt_Opacity, 0.0);             // premultiplied, alpha 0: added light only
}
