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

float hash11(float p) {
    p = fract(p * 0.1031);
    p *= p + 33.33;
    p *= p + p;
    return fract(p);
}

float hash12(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

float noise1D(float x) {
    float i = floor(x);
    float f = fract(x);
    float u = f * f * (3.0 - 2.0 * f);
    return mix(hash11(i), hash11(i + 1.0), u);
}

float noise2D(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(hash12(i), hash12(i + vec2(1.0, 0.0)), u.x),
        mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), u.x),
        u.y
    );
}

// Sharp alpine ridged multifractal 1D profile for crisp mountain silhouettes
float ridgedProfile(float x, float t, float seed, float bass, float mid) {
    float sum = 0.0;
    float amp = 0.56;
    float freq = 1.0;
    float weight = 1.0;
    for (int o = 0; o < 5; o++) {
        float fo = float(o);
        float drift = t * (0.045 + fo * 0.015) * (mod(fo, 2.0) < 0.5 ? 1.0 : -0.7);
        float n = noise1D(x * freq + seed * 17.3 + drift);
        float r = 1.0 - abs(n * 2.0 - 1.0);
        r = r * r * weight;
        weight = clamp(r * 1.45, 0.25, 1.0);
        float audioScale = (o < 2) ? (1.0 + bass * 0.65) : (1.0 + mid * 0.48);
        sum += r * amp * audioScale;
        freq *= 2.08;
        amp *= 0.49;
    }
    return sum;
}

// Evaluate mountain ridge Y (screen coords: 0=top, 1=bottom) with live audio + cursor deformation
float evalMountainY(float x, float layerIdx, float t, float mouseX, float mouseY,
                    float bass, float mid, float cursorEnergy, float cursorPresence, float intensity) {
    float depth = layerIdx / 5.0; // 0 = far horizon, 1 = near foreground
    float baseH = mix(0.45, 0.80, pow(depth, 1.05));
    float scaleX = mix(2.35, 1.20, depth);
    float ampY = mix(0.16, 0.22, depth);

    // Gentle valley framing so the centered editorial clock & date stay crisp and unobstructed
    float centerDip = 0.085 * exp(-pow((x - 0.5) * 2.5, 2.0)) * (1.0 - depth * 0.45);

    float ridge = ridgedProfile(x * scaleX + layerIdx * 3.1, t * (0.35 + depth * 0.45), layerIdx + 1.0, bass, mid);
    float audioLift = bass * 0.022 * (0.35 + 0.65 * depth) * intensity;
    float y = baseH + centerDip - ridge * ampY - audioLift;

    // Tactile cursor terrain deformation: lifts/sculpts peaks & sends elastic shockwaves
    float dx = x - mouseX;
    float layerYApprox = baseH - ampY * 0.45;
    float dyCursor = abs(mouseY - layerYApprox);
    float vertProximity = exp(-dyCursor * dyCursor * 10.0);
    float horizProx = exp(-dx * dx * mix(16.0, 26.0, depth));
    float cursorMask = horizProx * (0.35 + 0.65 * vertProximity) * cursorPresence;

    // Smooth uplift + travelling seismic wave along the ridge when cursor moves fast
    float sculpt = (0.048 + 0.060 * cursorEnergy) * cursorMask * (0.45 + 0.55 * depth) * intensity;
    float seismic = sin(abs(dx) * 34.0 - t * 7.5 + layerIdx) * exp(-dx * dx * 12.0)
                  * cursorEnergy * cursorPresence * 0.016 * (0.4 + 0.6 * depth) * intensity;

    return y - sculpt + seismic;
}

void main() {
    vec2 uv = qt_TexCoord0;
    float aspect = max(1.0, uResolution.x / max(1.0, uResolution.y));

    float cursorEnergy = clamp(uMouseVel.z, 0.0, 1.0);
    float cursorPresence = clamp(uMouseVel.w, 0.0, 1.0);
    float bass = uBass * uIntensity;
    float mid = uMid * uIntensity;
    float treble = uTreble * uIntensity;
    float t = uTime;

    // Strictly Nordic Gunmetal / Obsidian / Ice-Blue palette + live Spotify accent (zero green)
    vec3 colQuiet = vec3(0.42, 0.57, 0.80);
    vec3 colBal   = vec3(0.557, 0.761, 1.000); // #8ec2ff
    vec3 colPerf  = vec3(0.46, 0.86, 1.00);
    vec3 accent = (uProfile < 0.5)
        ? mix(colQuiet, colBal, uProfile * 2.0)
        : mix(colBal, colPerf, (uProfile - 0.5) * 2.0);
    accent = mix(accent, uSpotifyAccent.rgb, clamp(uSpotifyAccent.a, 0.0, 1.0));

    float nightDim = mix(1.0, 0.80, clamp(uNight, 0.0, 1.0));
    vec2 mouseShift = (uMouse - vec2(0.5, 0.5)) * uIntensity;

    // 1. Deep Obsidian Midnight Sky + subtle atmospheric horizon gradient
    vec3 skyTop = vec3(0.020, 0.029, 0.052);     // #05070d
    vec3 skyHorizon = vec3(0.064, 0.092, 0.148); // #101726
    vec3 col = mix(skyTop, skyHorizon, smoothstep(0.0, 0.72, uv.y));
    col += accent * exp(-pow((uv.y - 0.50) * 4.4, 2.0)) * (0.045 + 0.085 * bass) * uIntensity;

    // Subtle high-altitude sky stars / micro-glint (upper sky only, shimmering with treble)
    if (uv.y < 0.58) {
        vec2 starGrid = floor(uv * vec2(aspect * 72.0, 72.0));
        float sRand = hash12(starGrid);
        if (sRand > 0.986) {
            vec2 cellUV = fract(uv * vec2(aspect * 72.0, 72.0)) - 0.5;
            float starDot = exp(-dot(cellUV, cellUV) * 42.0);
            float twinkle = 0.55 + 0.45 * sin(t * 2.2 + sRand * 90.0);
            float skyFade = smoothstep(0.58, 0.18, uv.y);
            col += mix(accent, vec3(0.92, 0.96, 1.0), 0.7) * starDot * twinkle * skyFade * (0.25 + 0.90 * treble);
        }
    }

    // 2. Six Layered 3D Procedural Mountain Ranges (Back-to-Front with Parallax, Mist & Contour Lines)
    float eps = 0.0025;
    for (int i = 0; i < 6; i++) {
        float fi = float(i);
        float depth = fi / 5.0; // 0 = far, 1 = foreground

        // True depth parallax: distant peaks move subtly, foreground ridges shift strongly
        vec2 layerShift = mouseShift * vec2(0.014 + depth * 0.068, 0.006 + depth * 0.028);
        float lx = uv.x + layerShift.x;
        float ly = uv.y + layerShift.y;
        float mxLayer = uMouse.x + layerShift.x;
        float myLayer = uMouse.y + layerShift.y;

        float ry0 = evalMountainY(lx, fi, t, mxLayer, myLayer, bass, mid, cursorEnergy, cursorPresence, uIntensity);
        float ry1 = evalMountainY(lx + eps, fi, t, mxLayer, myLayer, bass, mid, cursorEnergy, cursorPresence, uIntensity);
        float slope = (ry1 - ry0) / eps;

        // Crisp anti-aliased mountain silhouette mask (1 below ridge, 0 above)
        float distFromRidge = ly - ry0;
        float aa = max(0.0012, 1.5 / max(1.0, uResolution.y));
        float mtnMask = smoothstep(-aa, aa, distFromRidge);

        if (mtnMask > 0.001) {
            // Directional slope shading (subtle moonlight from top-center + cursor spotlight)
            float slopeLight = clamp(0.5 - slope * 0.22, 0.0, 1.0);
            float downSlope = clamp(distFromRidge / mix(0.24, 0.36, depth), 0.0, 1.0);

            // Obsidian-gunmetal rock shading: distant layers are mistier, foreground is deeper obsidian
            vec3 farRock   = mix(vec3(0.055, 0.080, 0.132), accent * 0.34, 0.28);
            vec3 nearRock  = vec3(0.018, 0.025, 0.044);
            vec3 rockBase  = mix(farRock, nearRock, pow(depth, 0.85));

            // Add subtle rocky micro-facet texture on slopes
            float facet = noise2D(vec2(lx * (14.0 + depth * 12.0), distFromRidge * 28.0 + fi * 5.0));
            vec3 mtnCol = rockBase * (0.82 + 0.36 * slopeLight) + accent * facet * 0.028 * (1.0 - downSlope);

            // Valley depth fog darkening near bottom of each ridge & luminous mist near crest
            vec3 mistColor = mix(vec3(0.065, 0.098, 0.165), accent * 0.55, 0.38);
            float valleyMist = exp(-downSlope * 4.5) * (0.34 - depth * 0.16);
            mtnCol = mix(mtnCol, mistColor, valleyMist);

            // Architectural topographic contour lines inside the terrain (revealed by cursor + audio)
            vec2 dCur = (uv - uMouse) * vec2(aspect, 1.0);
            float curProx = exp(-dot(dCur, dCur) * 8.5) * cursorPresence;
            float elevField = (distFromRidge * 22.0 + facet * 0.65);
            float contour = smoothstep(0.91, 0.99, abs(sin(elevField * 3.14159)));
            float contourVis = clamp(curProx * (0.55 + 0.60 * cursorEnergy) + (0.04 + 0.16 * mid) * (1.0 - downSlope), 0.0, 1.0);
            mtnCol += mix(accent, vec3(0.88, 0.95, 1.0), 0.35) * contour * contourVis * (0.11 + 0.11 * depth) * uIntensity;

            // Cursor local slope illumination
            mtnCol += accent * curProx * (0.09 + 0.14 * cursorEnergy) * (0.4 + 0.6 * slopeLight) * uIntensity;

            // Blend mountain layer over sky/previous ridges
            col = mix(col, mtnCol, mtnMask);
        }

        // Crisp illuminated Fresnel ridgeline along the mountain crest (reacts to bass/treble + cursor)
        float rimWidth = 0.0018 + 0.0007 * treble + 0.0005 * depth;
        float rim = exp(-pow(distFromRidge / rimWidth, 2.0));
        vec2 dCurRim = (uv - uMouse) * vec2(aspect, 1.0);
        float curRimBoost = 1.0 + exp(-dot(dCurRim, dCurRim) * 11.0) * cursorPresence * (0.65 + 1.0 * cursorEnergy);
        float rimStrength = min(1.15, 0.22 + 0.48 * bass + 0.36 * treble + 0.10 * uProfile) * (0.45 + 0.55 * depth) * uIntensity;
        vec3 rimCol = mix(accent, vec3(0.90, 0.96, 1.0), 0.40 + 0.25 * depth);
        col += rimCol * rim * rimStrength * curRimBoost * 0.52;
    }

    // 3. Night dim + subtle micro-dither (zero 8-bit banding)
    float dither = (hash12(uv * uResolution) - 0.5) / 255.0;
    col = clamp(col * nightDim + dither, 0.0, 1.0);

    fragColor = vec4(col, 1.0) * qt_Opacity;
}
