#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

static inline float clampf(float x, float a, float b) {
    return x < a ? a : (x > b ? b : x);
}
static inline float mixf(float a, float b, float t) {
    return a + (b - a) * t;
}
static inline float fractf(float x) {
    return x - floorf(x);
}
static inline float smoothstepf(float e0, float e1, float x) {
    float t = clampf((x - e0) / (e1 - e0), 0.0f, 1.0f);
    return t * t * (3.0f - 2.0f * t);
}

static inline float hash11(float p) {
    p = fractf(p * 0.1031f);
    p *= p + 33.33f;
    p *= p + p;
    return fractf(p);
}

static inline float hash12(float px, float py) {
    float x = fractf(px * 0.1031f);
    float y = fractf(py * 0.1031f);
    float z = fractf(px * 0.1031f);
    float d = x * (y + 33.33f) + y * (z + 33.33f) + z * (x + 33.33f);
    x += d; y += d; z += d;
    return fractf((x + y) * z);
}

static inline float noise1D(float x) {
    float i = floorf(x);
    float f = x - i;
    float u = f * f * (3.0f - 2.0f * f);
    return mixf(hash11(i), hash11(i + 1.0f), u);
}

static inline float noise2D(float px, float py) {
    float ix = floorf(px), iy = floorf(py);
    float fx = px - ix, fy = py - iy;
    float ux = fx * fx * (3.0f - 2.0f * fx);
    float uy = fy * fy * (3.0f - 2.0f * fy);
    float a = mixf(hash12(ix, iy), hash12(ix + 1.0f, iy), ux);
    float b = mixf(hash12(ix, iy + 1.0f), hash12(ix + 1.0f, iy + 1.0f), ux);
    return mixf(a, b, uy);
}

static float ridgedProfile(float x, float t, float seed) {
    float sum = 0.0f, amp = 0.56f, freq = 1.0f, weight = 1.0f;
    for (int o = 0; o < 5; o++) {
        float fo = (float)o;
        float drift = t * (0.045f + fo * 0.015f) * ((o % 2 == 0) ? 1.0f : -0.7f);
        float n = noise1D(x * freq + seed * 17.3f + drift);
        float r = 1.0f - fabsf(n * 2.0f - 1.0f);
        r = r * r * weight;
        weight = clampf(r * 1.45f, 0.25f, 1.0f);
        sum += r * amp;
        freq *= 2.08f;
        amp *= 0.49f;
    }
    return sum;
}

static float evalMountainY(float x, float layerIdx, float t) {
    float depth = layerIdx / 5.0f;
    float baseH = mixf(0.45f, 0.80f, powf(depth, 1.05f));
    float scaleX = mixf(2.35f, 1.20f, depth);
    float ampY = mixf(0.16f, 0.22f, depth);
    float centerDip = 0.085f * expf(-powf((x - 0.5f) * 2.5f, 2.0f)) * (1.0f - depth * 0.45f);
    float ridge = ridgedProfile(x * scaleX + layerIdx * 3.1f, t * (0.35f + depth * 0.45f), layerIdx + 1.0f);
    return baseH + centerDip - ridge * ampY;
}

int main(int argc, char **argv) {
    const int W = 3840;
    const int H = 2160;
    const char *out_path = (argc > 1) ? argv[1] : "/tmp/obsidian_peaks_4k.ppm";

    FILE *fp = fopen(out_path, "wb");
    if (!fp) { perror("fopen"); return 1; }
    fprintf(fp, "P6\n%d %d\n255\n", W, H);

    const float aspect = (float)W / (float)H;
    const float t = 14.2f; // crisp alpine composition frame
    const float accR = (argc >= 5) ? (float)atof(argv[2]) : 0.557f;
    const float accG = (argc >= 5) ? (float)atof(argv[3]) : 0.761f;
    const float accB = (argc >= 5) ? (float)atof(argv[4]) : 1.000f;
    const float eps = 0.0025f;
    const float aa = 1.5f / (float)H;

    // Precompute ridge Y and slope for all 6 layers across W columns (makes 4K instant!)
    float *ridgeY = (float *)malloc(sizeof(float) * 6 * W);
    float *ridgeSlope = (float *)malloc(sizeof(float) * 6 * W);
    for (int i = 0; i < 6; i++) {
        float fi = (float)i;
        for (int x = 0; x < W; x++) {
            float u = ((float)x + 0.5f) / (float)W;
            float ry0 = evalMountainY(u, fi, t);
            float ry1 = evalMountainY(u + eps, fi, t);
            ridgeY[i * W + x] = ry0;
            ridgeSlope[i * W + x] = (ry1 - ry0) / eps;
        }
    }

    uint8_t *row = (uint8_t *)malloc((size_t)W * 3);
    for (int y = 0; y < H; y++) {
        float v = ((float)y + 0.5f) / (float)H;
        float skyT = smoothstepf(0.0f, 0.72f, v);
        float horGlow = expf(-powf((v - 0.50f) * 4.4f, 2.0f)) * 0.055f;

        for (int x = 0; x < W; x++) {
            float u = ((float)x + 0.5f) / (float)W;

            // 1. Deep Obsidian Midnight Sky + palette-tinted horizon gradient
            float skyTopR = mixf(0.018f, accR * 0.11f, 0.72f);
            float skyTopG = mixf(0.018f, accG * 0.11f, 0.72f);
            float skyTopB = mixf(0.020f, accB * 0.11f, 0.72f);
            float skyHorR = mixf(0.042f, accR * 0.28f, 0.80f);
            float skyHorG = mixf(0.042f, accG * 0.28f, 0.80f);
            float skyHorB = mixf(0.046f, accB * 0.28f, 0.80f);
            float cr = mixf(skyTopR, skyHorR, skyT) + accR * horGlow;
            float cg = mixf(skyTopG, skyHorG, skyT) + accG * horGlow;
            float cb = mixf(skyTopB, skyHorB, skyT) + accB * horGlow;

            // High-altitude stars
            if (v < 0.58f) {
                float sx = floorf(u * aspect * 72.0f);
                float sy = floorf(v * 72.0f);
                float sRand = hash12(sx, sy);
                if (sRand > 0.986f) {
                    float cx = fractf(u * aspect * 72.0f) - 0.5f;
                    float cy = fractf(v * 72.0f) - 0.5f;
                    float starDot = expf(-(cx * cx + cy * cy) * 42.0f);
                    float twinkle = 0.55f + 0.45f * sinf(t * 2.2f + sRand * 90.0f);
                    float skyFade = smoothstepf(0.58f, 0.18f, v);
                    float sVal = starDot * twinkle * skyFade * 0.34f;
                    cr += mixf(accR, 0.96f, 0.55f) * sVal;
                    cg += mixf(accG, 0.96f, 0.55f) * sVal;
                    cb += mixf(accB, 0.98f, 0.55f) * sVal;
                }
            }

            // 2. Six Layered Mountain Ranges
            for (int i = 0; i < 6; i++) {
                float fi = (float)i;
                float depth = fi / 5.0f;
                float ry0 = ridgeY[i * W + x];
                float dist = v - ry0;
                float mtnMask = smoothstepf(-aa, aa, dist);

                if (mtnMask > 0.001f) {
                    float slope = ridgeSlope[i * W + x];
                    float slopeLight = clampf(0.5f - slope * 0.22f, 0.0f, 1.0f);
                    float downSlope = clampf(dist / mixf(0.24f, 0.36f, depth), 0.0f, 1.0f);

                    float farR = mixf(0.036f, accR * 0.36f, 0.76f);
                    float farG = mixf(0.036f, accG * 0.36f, 0.76f);
                    float farB = mixf(0.040f, accB * 0.36f, 0.76f);
                    float nearR = mixf(0.014f, accR * 0.10f, 0.62f);
                    float nearG = mixf(0.014f, accG * 0.10f, 0.62f);
                    float nearB = mixf(0.016f, accB * 0.10f, 0.62f);
                    float dp = powf(depth, 0.85f);
                    float baseR = mixf(farR, nearR, dp);
                    float baseG = mixf(farG, nearG, dp);
                    float baseB = mixf(farB, nearB, dp);

                    float facet = noise2D(u * (14.0f + depth * 12.0f), dist * 28.0f + fi * 5.0f);
                    float shade = 0.82f + 0.36f * slopeLight;
                    float fBoost = facet * 0.032f * (1.0f - downSlope);
                    float mr = baseR * shade + accR * fBoost;
                    float mg = baseG * shade + accG * fBoost;
                    float mb = baseB * shade + accB * fBoost;

                    float mistR = mixf(0.044f, accR * 0.50f, 0.80f);
                    float mistG = mixf(0.044f, accG * 0.50f, 0.80f);
                    float mistB = mixf(0.048f, accB * 0.50f, 0.80f);
                    float valleyMist = expf(-downSlope * 4.5f) * (0.38f - depth * 0.16f);
                    mr = mixf(mr, mistR, valleyMist);
                    mg = mixf(mg, mistG, valleyMist);
                    mb = mixf(mb, mistB, valleyMist);

                    // Subtle architectural contour lines
                    float elevField = dist * 22.0f + facet * 0.65f;
                    float contour = smoothstepf(0.91f, 0.99f, fabsf(sinf(elevField * 3.1415926f)));
                    float contourVis = 0.07f * (1.0f - downSlope);
                    float cBoost = contour * contourVis * (0.11f + 0.11f * depth);
                    mr += mixf(accR, 0.96f, 0.25f) * cBoost;
                    mg += mixf(accG, 0.95f, 0.25f) * cBoost;
                    mb += mixf(accB, 0.97f, 0.25f) * cBoost;

                    cr = mixf(cr, mr, mtnMask);
                    cg = mixf(cg, mg, mtnMask);
                    cb = mixf(cb, mb, mtnMask);
                }

                // Crisp Fresnel ridgeline
                float rimWidth = 0.0018f + 0.0005f * depth;
                float rim = expf(-powf(dist / rimWidth, 2.0f));
                float rimStr = 0.34f * (0.45f + 0.55f * depth) * 0.56f;
                float rw = 0.28f + 0.20f * depth;
                cr += mixf(accR, 0.98f, rw) * rim * rimStr;
                cg += mixf(accG, 0.96f, rw) * rim * rimStr;
                cb += mixf(accB, 0.98f, rw) * rim * rimStr;
            }

            // Micro-dither
            float dither = (hash12((float)x, (float)y) - 0.5f) / 255.0f;
            row[x * 3 + 0] = (uint8_t)(clampf(cr + dither, 0.0f, 1.0f) * 255.0f + 0.5f);
            row[x * 3 + 1] = (uint8_t)(clampf(cg + dither, 0.0f, 1.0f) * 255.0f + 0.5f);
            row[x * 3 + 2] = (uint8_t)(clampf(cb + dither, 0.0f, 1.0f) * 255.0f + 0.5f);
        }
        fwrite(row, 1, (size_t)W * 3, fp);
    }

    free(row);
    free(ridgeY);
    free(ridgeSlope);
    fclose(fp);
    return 0;
}
