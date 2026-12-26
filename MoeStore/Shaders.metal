#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

static float dotg(device const float *T, int ch, int sel, float2 d) {
    int g = 256 + ch * 512 + int(T[sel & 255]) * 2;
    return d.x * T[g] + d.y * T[g + 1];
}

static float noise2(device const float *T, int ch, float2 v) {
    float2 p = v + 4096.0;
    int2 b = int2(p);
    float2 r = p - float2(b), s = r * r * (3.0 - 2.0 * r);
    int i = int(T[b.x & 255]), j = int(T[(b.x + 1) & 255]);
    float a = mix(dotg(T, ch, i + b.y, r), dotg(T, ch, j + b.y, r - float2(1, 0)), s.x);
    float c = mix(dotg(T, ch, i + b.y + 1, r - float2(0, 1)), dotg(T, ch, j + b.y + 1, r - float2(1, 1)), s.x);
    return mix(a, c, s.y);
}

// noise2 for channels 0 and 1 at once: they share the whole lattice lookup
static float2 noise2x2(device const float *T, float2 v) {
    float2 p = v + 4096.0;
    int2 b = int2(p);
    float2 r = p - float2(b), s = r * r * (3.0 - 2.0 * r);
    int i = int(T[b.x & 255]), j = int(T[(b.x + 1) & 255]);
    int k00 = i + b.y, k10 = j + b.y, k01 = k00 + 1, k11 = k10 + 1;
    float2 r10 = r - float2(1, 0), r01 = r - float2(0, 1), r11 = r - float2(1, 1);
    float2 a = mix(float2(dotg(T, 0, k00, r), dotg(T, 1, k00, r)),
                   float2(dotg(T, 0, k10, r10), dotg(T, 1, k10, r10)), float2(s.x));
    float2 c = mix(float2(dotg(T, 0, k01, r01), dotg(T, 1, k01, r01)),
                   float2(dotg(T, 0, k11, r11), dotg(T, 1, k11, r11)), float2(s.x));
    return mix(a, c, float2(s.y));
}

static float turb(device const float *T, int ch, float2 p, int octaves) {
    float sum = 0, ratio = 1;
    for (int o = 0; o < octaves; o++, ratio *= 2) sum += noise2(T, ch, p * ratio) / ratio;
    return saturate((sum + 1) * 0.5);
}

[[ stitchable ]] half4 fog(float2 pos, half4 color,
                           device const float *base, int n1, device const float *warp, int n2,
                           device const float *grain, int n3, float2 drift, float2 freq) {
    float2 p = pos - drift;
    float2 q = p * 0.006;
    float2 w = saturate((noise2x2(warp, q) + noise2x2(warp, q * 2) / 2 + 1) * 0.5);
    float f = saturate(2.6 * turb(base, 0, (p + 140.0 * (w - 0.5)) * freq, 2) - 0.8);
    float g = saturate(3.0 * turb(grain, 0, p * 0.75, 1) - 1.0);
    int k = min(int(saturate(f + 0.6 * g - 0.3) * 4.0), 3);
    const half3 c[4] = { half3(0.16, 0.17, 0.24), half3(0.42, 0.44, 0.54),
                         half3(0.70, 0.72, 0.82), half3(0.94, 0.95, 0.98) };
    return half4(c[k], 1);
}

// One triangle covering the whole layer, for MetalView
vertex float4 fullScreen(uint i [[vertex_id]]) {
    return float4(float2((i << 1) & 2, i & 2) * 2.0 - 1.0, 0, 1);
}

// u = { pixels per point, frequency }
// SVG filters default to linearRGB, so convert the result to sRGB
fragment float4 tvStatic(float4 pos [[position]], constant float *u [[buffer(0)]],
                         device const float *T [[buffer(1)]]) {
    float v = saturate(3.0 * turb(T, 0, pos.xy / u[0] * u[1], 1) - 1.0);
    float s = v <= 0.0031308 ? v * 12.92 : 1.055 * pow(v, 1.0 / 2.4) - 0.055;
    return float4(float3(s), 1);
}

// One pixel of the 130x225 plasma. u = the seven wrapped phases, then the scroll
fragment float4 plasma(float4 pos [[position]], constant float *u [[buffer(0)]]) {
    float X = floor(pos.x), Y = floor(pos.y);
    float x = X + 16 * sin(Y * 0.041 + u[0]) + 9 * sin((X + Y) * 0.027 - u[1]);
    float y = Y + 18 * sin(X * 0.047 - u[2]) + 8 * sin((X - Y) * 0.033 + u[3]);
    float r = length(float2(x - 38, y - 80));
    float pull = 4.2 * exp(-r / 70) * (1 + 0.25 * sin(u[4]));
    float f = r * 0.075 * exp(-r / 130) + pull + 0.55 * sin(x * 0.031 + u[5])
        + 0.55 * sin(y * 0.023 - u[6]) - u[7];
    float3 p = 0.5 + 0.5 * cos(2 * M_PI_F * (f - float3(0, 1, 2) / 3));
    return float4((20 + 235 * min(float3(1), p * p * 1.5)) / 255, 1);
}
