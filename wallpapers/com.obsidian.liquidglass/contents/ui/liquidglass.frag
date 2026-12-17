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

// Sculptural ribbon center Y and half-thickness at screen X in [0..aspect]
void evalRibbon(float xNorm, float t, float idx, float audioBass, float audioMid,
                out float centerY, out float halfThick, out float slope) {
    float phase = idx * 1.18;
    float f1 = 2.6 + idx * 0.35;
    float f2 = 4.9 - idx * 0.42;
    float amp = (0.048 + 0.014 * sin(idx * 2.1 + t * 0.18)) * (1.0 + audioBass * 0.55);

    float dx = 0.002;
    float w0 = sin(xNorm * f1 + t * (0.36 + idx * 0.06) + phase) * amp
             + cos(xNorm * f2 - t * (0.24 + idx * 0.04) + phase * 1.4) * (amp * 0.42)
             + sin(xNorm * 8.5 + t * 0.7 + idx) * (0.006 * audioMid);

    float w1 = sin((xNorm + dx) * f1 + t * (0.36 + idx * 0.06) + phase) * amp
             + cos((xNorm + dx) * f2 - t * (0.24 + idx * 0.04) + phase * 1.4) * (amp * 0.42)
             + sin((xNorm + dx) * 8.5 + t * 0.7 + idx) * (0.006 * audioMid);

    // Gentle sculptural S-curve sweep across lower-mid canvas (matching Concept A)
    float baseSweep0 = 0.57 + 0.065 * sin((xNorm - 0.15) * 3.14159) + (idx - 2.0) * 0.022;
    float baseSweep1 = 0.57 + 0.065 * sin(((xNorm + dx) - 0.15) * 3.14159) + (idx - 2.0) * 0.022;

    centerY = baseSweep0 + w0;
    slope = ((baseSweep1 + w1) - centerY) / dx;

    // Varying ribbon depth/pinch along X so glass folds feel 3D
    halfThick = 0.052 + 0.028 * cos(xNorm * 3.6 + t * 0.28 + idx * 1.7)
                      + 0.012 * audioBass;
}

void main() {
    vec2 uv = qt_TexCoord0;
    float aspect = max(1.0, uResolution.x / max(1.0, uResolution.y));

    // Tactile cursor parallax & kinetic presence
    float cursorEnergy = clamp(uMouseVel.z, 0.0, 1.0);
    float cursorPresence = clamp(uMouseVel.w, 0.0, 1.0);
    vec2 mouseOffset = (uMouse - vec2(0.5, 0.5)) * 0.055 * uIntensity;
    vec2 p = uv + mouseOffset * vec2(1.0, 0.75);

    // Thermal profile accent tinting: Quiet (cool slate) -> Balanced (#8ec2ff) -> Performance (electric cyan-ice)
    vec3 colQuiet = vec3(0.42, 0.57, 0.78);
    vec3 colBal   = vec3(0.557, 0.761, 1.000); // #8ec2ff
    vec3 colPerf  = vec3(0.46, 0.85, 1.00);
    vec3 accent = (uProfile < 0.5)
        ? mix(colQuiet, colBal, uProfile * 2.0)
        : mix(colBal, colPerf, (uProfile - 0.5) * 2.0);
    accent = mix(accent, uSpotifyAccent.rgb, clamp(uSpotifyAccent.a, 0.0, 1.0));

    // Night factor deepens abyssal vignette slightly
    float nightDim = mix(1.0, 0.78, clamp(uNight, 0.0, 1.0));

    // 1. Deep Nordic Gunmetal base atmosphere
    vec2 centerClock = vec2(0.50, 0.36) + mouseOffset * 0.4;
    vec2 dClock = (uv - centerClock) * vec2(aspect, 1.0);
    float distClock = length(dClock);

    vec3 bgDeep = vec3(0.031, 0.045, 0.075);   // #080b13
    vec3 bgMid  = vec3(0.068, 0.098, 0.155);   // #111927
    vec3 col = mix(bgMid, bgDeep, smoothstep(0.05, 1.05, length((uv - vec2(0.5, 0.45)) * vec2(aspect * 0.75, 1.0))));
    col *= nightDim;

    // 2. Reactive soft halo behind centered editorial clock (pulsing with bass + CPU + profile)
    float haloBoost = (0.30 + 0.52 * uBass + 0.24 * uCpu + 0.14 * uProfile) * uIntensity;
    float haloRadius = 0.22 + 0.10 * uBass + 0.05 * uCpu;
    float halo = exp(-(distClock * distClock) / (2.0 * haloRadius * haloRadius));
    float haloCore = exp(-(distClock * distClock) / (2.0 * 0.018));
    col += accent * (halo * 0.36 + haloCore * 0.20) * haloBoost;

    // Liquid-glass caustic specular lens following the cursor
    vec2 dMouse = (uv - uMouse) * vec2(aspect, 1.0);
    float dMouseSq = dot(dMouse, dMouse);
    float cursorHalo = exp(-dMouseSq * 10.0) * (0.11 + 0.16 * cursorEnergy) * cursorPresence * uIntensity;
    float cursorCore = exp(-dMouseSq * 55.0) * (0.08 + 0.18 * cursorEnergy) * cursorPresence * uIntensity;
    col += accent * cursorHalo + mix(accent, vec3(0.92, 0.96, 1.0), 0.65) * cursorCore;

    // 3. Sculptural Liquid Glass ribbons (5 layered folds)
    float t = uTime;
    float flowShift = uMouse.x * 0.08;
    for (int i = 0; i < 5; i++) {
        float fi = float(i);
        float depthWeight = 0.65 + fi * 0.09;
        vec2 rp = uv + mouseOffset * (0.4 + fi * 0.22);

        float cy, ht, slp;
        evalRibbon(rp.x + flowShift * (fi * 0.15), t, fi, uBass * uIntensity, uMid * uIntensity, cy, ht, slp);

        // Local liquid-glass bending, ripple & lens swell around cursor
        vec2 toCursor = (rp - uMouse) * vec2(aspect, 1.0);
        float cDistSq = dot(toCursor, toCursor);
        float cDist = sqrt(cDistSq);
        float cProx = exp(-cDistSq * 14.0) * cursorPresence;
        float pushSign = (rp.y - uMouse.y) / sqrt((rp.y - uMouse.y) * (rp.y - uMouse.y) + 0.008);
        float ripple = sin(cDist * 28.0 - t * 6.0) * cProx * cursorEnergy * 0.012;
        cy += (pushSign * 0.032 * (0.45 + 0.55 * cursorEnergy) * cProx + ripple) * depthWeight * uIntensity;
        ht += 0.014 * cProx * (0.35 + 0.65 * cursorEnergy) * uIntensity;

        float dy = rp.y - cy;
        float dist = abs(dy);

        // Smooth translucent dark glass interior mask
        float bodyMask = 1.0 - smoothstep(ht - 0.008, ht + 0.008, dist);

        // Internal glass refraction shading (darker shadow trough + crisp center sheen)
        float normY = clamp(dy / max(0.001, ht), -1.0, 1.0);
        vec3 glassBody = mix(vec3(0.025, 0.036, 0.062), vec3(0.095, 0.145, 0.225), pow(1.0 - abs(normY), 2.2));
        // Subtle iridescent wave light modulated by slope
        float slopeSheen = clamp(0.5 + slp * 0.85, 0.0, 1.0);
        glassBody += accent * (0.07 + 0.10 * uTreble * uIntensity) * slopeSheen * (1.0 - abs(normY));

        // Alpha blends layered glass cleanly over background & lower ribbons
        float glassAlpha = bodyMask * (0.46 + 0.07 * depthWeight);
        col = mix(col, glassBody, glassAlpha);

        // Fresnel crisp specular edge ridges (top & bottom rim reflections like Concept A)
        float topDist = abs(dy + ht);
        float botDist = abs(dy - ht);
        float edgeWidth = 0.0022 + 0.0008 * uTreble;
        float topRim = exp(-pow(topDist / edgeWidth, 2.0));
        float botRim = exp(-pow(botDist / (edgeWidth * 1.15), 2.0));

        // Modulate rim highlight along curve angle, audio shimmer, and cursor glint
        float rimMod = 0.55 + 0.45 * sin(rp.x * 5.0 + fi * 1.4 - t * 0.4);
        float rimEnergy = (0.34 + 0.42 * uBass + 0.30 * uMid + 0.16 * uProfile) * uIntensity;
        float cursorGlint = 1.0 + cProx * (0.55 + 1.05 * cursorEnergy);
        vec3 rimColor = mix(accent, vec3(0.86, 0.94, 1.0), 0.35 + 0.25 * rimMod + 0.25 * cProx);

        col += rimColor * (topRim * 0.85 + botRim * 0.55) * rimMod * rimEnergy * cursorGlint * 0.45;
    }

    // Subtle film-free micro dither to keep 8-bit dark blue gradients silky smooth
    float dither = (hash12(uv * uResolution) - 0.5) / 255.0;
    col = clamp(col + dither, 0.0, 1.0);

    fragColor = vec4(col, 1.0) * qt_Opacity;
}
