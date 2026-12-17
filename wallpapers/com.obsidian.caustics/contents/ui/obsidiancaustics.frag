#version 450

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float uTime;
    float uBass;
    float uMid;
    float uTreble;
    float uCpu;
    float uProfile;
    float uNight;
    float uIntensity;
    vec2 uResolution;
    vec2 uMouse;
    vec4 uSpotifyAccent;
    vec4 uMouseVel;
};

float hash12(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

// Smooth value noise with cubic Hermite interpolation
float vnoise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    float a = hash12(i);
    float b = hash12(i + vec2(1.0, 0.0));
    float c = hash12(i + vec2(0.0, 1.0));
    float d = hash12(i + vec2(1.0, 1.0));
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

// 2D rotation matrix for multi-octave domain warping
mat2 rot2(float a) {
    float c = cos(a);
    float s = sin(a);
    return mat2(c, -s, s, c);
}

float fbm(vec2 p) {
    float val = 0.0;
    float amp = 0.52;
    mat2 r = rot2(0.58);
    for (int i = 0; i < 4; i++) {
        val += amp * vnoise(p);
        p = r * p * 2.03 + vec2(1.7, 9.2);
        amp *= 0.48;
    }
    return val;
}

// 3D Obsidian Liquid Glass heightfield (domain-warped silk + audio swell + cursor gravity well)
float evalHeight(vec2 p, float t, vec2 mouseP, float bass, float mid, float treble,
                 float cursorEnergy, float cursorPresence, float intensity) {
    // Macro slow-flowing silk warp
    vec2 q = vec2(
        fbm(p * 1.15 + vec2(t * 0.11, -t * 0.08)),
        fbm(p * 1.15 + vec2(-t * 0.09 + 4.2, t * 0.12 + 1.8))
    );

    // Secondary fluid fold driven by mid frequencies
    vec2 r = vec2(
        fbm(p * 1.65 + q * (1.85 + mid * 0.55) + vec2(t * 0.07, 2.6)),
        fbm(p * 1.65 + q * (1.85 + mid * 0.55) + vec2(-t * 0.06 + 7.1, 5.3))
    );

    float ridge = fbm(p * 1.45 + r * (1.65 + bass * 0.45));

    // Sculptural caustic crest shaping (sharp crystalline folds)
    float silk = 1.0 - abs(ridge * 2.0 - 1.0);
    float h = pow(clamp(silk, 0.0, 1.0), 1.65) * (0.62 + 0.35 * bass * intensity);

    // Subtle treble micro-ripple along the glass surface
    float micro = sin((p.x * 7.5 + r.x * 4.0) + t * 0.9) * cos((p.y * 6.5 - r.y * 4.0) - t * 0.7);
    h += micro * (0.018 + 0.045 * treble * intensity);

    // Tactile 3D cursor gravity well + concentric liquid ripples
    vec2 dm = p - mouseP;
    float distSq = dot(dm, dm);
    float dist = sqrt(distSq);
    float well = exp(-distSq * 6.5) * cursorPresence;
    float ringWave = sin(dist * 22.0 - t * 6.5) * exp(-distSq * 4.2) * cursorEnergy * cursorPresence;

    h -= well * (0.14 + 0.18 * cursorEnergy) * intensity;
    h += ringWave * 0.075 * intensity;

    return h;
}

void main() {
    vec2 uv = qt_TexCoord0;
    float aspect = max(1.0, uResolution.x / max(1.0, uResolution.y));

    float cursorEnergy = clamp(uMouseVel.z, 0.0, 1.0);
    float cursorPresence = clamp(uMouseVel.w, 0.0, 1.0);
    float bass = uBass * uIntensity;
    float mid = uMid * uIntensity;
    float treble = uTreble * uIntensity;

    // Aspect-corrected coordinates with smooth parallax
    vec2 parallax = (uMouse - vec2(0.5, 0.5)) * 0.055 * uIntensity;
    vec2 p = (uv - vec2(0.5, 0.5)) * vec2(aspect, 1.0) + parallax * vec2(1.0, 0.75);
    vec2 mouseP = (uMouse - vec2(0.5, 0.5)) * vec2(aspect, 1.0) + parallax * vec2(1.0, 0.75);

    // Thermal profile + Spotify live accent palette
    vec3 colQuiet = vec3(0.40, 0.56, 0.80);
    vec3 colBal   = vec3(0.557, 0.761, 1.000); // #8ec2ff
    vec3 colPerf  = vec3(0.42, 0.88, 1.00);
    vec3 accent = (uProfile < 0.5)
        ? mix(colQuiet, colBal, uProfile * 2.0)
        : mix(colBal, colPerf, (uProfile - 0.5) * 2.0);
    accent = mix(accent, uSpotifyAccent.rgb, clamp(uSpotifyAccent.a, 0.0, 1.0));

    // Complementary cool rim color for subtle prism dispersion
    vec3 accentCool = mix(accent.gbr, vec3(0.68, 0.84, 1.0), 0.55);
    vec3 accentWarm = mix(accent.brg, vec3(0.95, 0.86, 1.0), 0.45);

    float nightDim = mix(1.0, 0.78, clamp(uNight, 0.0, 1.0));
    float t = uTime;

    // Evaluate heightfield + analytical surface normal (3 samples only -> fast 60 FPS)
    float eps = 0.0045;
    float h0 = evalHeight(p, t, mouseP, bass, mid, treble, cursorEnergy, cursorPresence, uIntensity);
    float hx = evalHeight(p + vec2(eps, 0.0), t, mouseP, bass, mid, treble, cursorEnergy, cursorPresence, uIntensity);
    float hy = evalHeight(p + vec2(0.0, eps), t, mouseP, bass, mid, treble, cursorEnergy, cursorPresence, uIntensity);

    vec3 N = normalize(vec3((h0 - hx) / eps * 0.48, (h0 - hy) / eps * 0.48, 1.0));
    vec3 V = vec3(0.0, 0.0, 1.0);

    // 1. Deep Obsidian base atmosphere
    vec3 bgDeep = vec3(0.020, 0.028, 0.048); // #05070c
    vec3 bgMid  = vec3(0.052, 0.076, 0.125); // #0d1320
    float vignette = smoothstep(0.05, 1.15, length((uv - vec2(0.5, 0.44)) * vec2(aspect * 0.75, 1.0)));
    vec3 col = mix(bgMid, bgDeep, vignette) * nightDim;

    // 2. Studio zenith key light (behind centered editorial clock)
    vec3 keyPos = vec3(0.0, -0.14, 0.85);
    vec3 Lkey = normalize(keyPos - vec3(p, h0 * 0.25));
    vec3 Hkey = normalize(Lkey + V);
    float diffKey = max(dot(N, Lkey), 0.0);
    float specKey = pow(max(dot(N, Hkey), 0.0), 34.0);
    float fresnel = pow(1.0 - max(dot(N, V), 0.0), 3.2);

    // Deep obsidian glass body shading
    vec3 glassTint = mix(vec3(0.022, 0.032, 0.056), accent * 0.28, clamp(h0 * 1.1, 0.0, 1.0));
    col = mix(col, glassTint, 0.65);
    col += accent * diffKey * (0.10 + 0.14 * bass + 0.07 * uCpu) * uIntensity;

    // 3. Optical Caustic Ridges + Chromatic Prism Dispersion on sharpest folds
    float crest = smoothstep(0.42, 0.88, h0);
    float dispStrength = (0.28 + 0.55 * treble + 0.35 * cursorEnergy) * uIntensity;
    vec3 specRGB = vec3(
        pow(max(dot(normalize(N + vec3(0.035, 0.0, 0.0)), Hkey), 0.0), 42.0),
        specKey,
        pow(max(dot(normalize(N - vec3(0.035, 0.015, 0.0)), Hkey), 0.0), 42.0)
    );
    vec3 prismColor = specRGB.r * accentWarm * 0.45 + specRGB.g * mix(accent, vec3(0.95, 0.98, 1.0), 0.5) + specRGB.b * accentCool * 0.55;
    col += prismColor * (0.48 + 0.55 * bass + 0.40 * mid) * dispStrength;

    // Crisp Fresnel silver-glass rim along obsidian ridges
    float rimIntensity = (0.32 + 0.48 * bass + 0.30 * mid + 0.18 * uProfile) * uIntensity;
    col += mix(accent, vec3(0.88, 0.95, 1.0), 0.45) * fresnel * (0.35 + 0.65 * crest) * rimIntensity;

    // 4. Breathing studio halo behind the editorial clock
    vec2 dClock = (uv - (vec2(0.50, 0.36) + parallax * 0.35)) * vec2(aspect, 1.0);
    float distClock = length(dClock);
    float haloBoost = (0.26 + 0.48 * bass + 0.22 * uCpu + 0.14 * uProfile) * uIntensity;
    float haloRadius = 0.23 + 0.09 * bass + 0.04 * uCpu;
    float halo = exp(-(distClock * distClock) / (2.0 * haloRadius * haloRadius));
    col += accent * halo * 0.30 * haloBoost;

    // 5. Cursor point light + optical reflection on the 3D obsidian surface
    vec3 cursorLightPos = vec3(mouseP, 0.38);
    vec3 Lcur = normalize(cursorLightPos - vec3(p, h0 * 0.25));
    vec3 Hcur = normalize(Lcur + V);
    float dCurSq = dot(p - mouseP, p - mouseP);
    float curAtten = exp(-dCurSq * 5.2) * cursorPresence;
    float specCur = pow(max(dot(N, Hcur), 0.0), 48.0);
    float diffCur = max(dot(N, Lcur), 0.0);

    vec3 curColor = mix(accent, vec3(0.92, 0.97, 1.0), 0.52);
    col += accent * diffCur * curAtten * (0.14 + 0.16 * cursorEnergy) * uIntensity;
    col += curColor * specCur * curAtten * (0.45 + 0.85 * cursorEnergy) * uIntensity;

    // Tight optical lens glint right at cursor
    float curGlint = exp(-dCurSq * 42.0) * (0.07 + 0.16 * cursorEnergy) * cursorPresence * uIntensity;
    col += vec3(0.92, 0.96, 1.0) * curGlint;

    // 6. Ultra-subtle precision optical micro-grid revealed ONLY by cursor light & bass crests
    vec2 gridUV = fract(p * 18.0 + N.xy * 0.35);
    float gLine = smoothstep(0.965, 1.0, max(gridUV.x, gridUV.y));
    float gridReveal = clamp(curAtten * 0.85 + crest * bass * 0.45, 0.0, 1.0);
    col += accent * gLine * gridReveal * 0.08 * uIntensity;

    // Film-free micro-dither to eliminate 8-bit banding on dark obsidian gradients
    float dither = (hash12(uv * uResolution) - 0.5) / 255.0;
    col = clamp(col * nightDim + dither, 0.0, 1.0);

    fragColor = vec4(col, 1.0) * qt_Opacity;
}
