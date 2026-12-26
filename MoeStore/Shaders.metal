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

static float turb(device const float *T, int ch, float2 p, int octaves) {
    float sum = 0, ratio = 1;
    for (int o = 0; o < octaves; o++, ratio *= 2) sum += noise2(T, ch, p * ratio) / ratio;
    return saturate((sum + 1) * 0.5);
}

[[ stitchable ]] half4 fog(float2 pos, half4 color,
                           device const float *base, int n1, device const float *warp, int n2,
                           device const float *grain, int n3, float2 drift, float2 freq) {
    float2 p = pos - drift;
    float2 w = float2(turb(warp, 0, p * 0.006, 2), turb(warp, 1, p * 0.006, 2));
    float f = saturate(2.6 * turb(base, 0, (p + 140.0 * (w - 0.5)) * freq, 2) - 0.8);
    float g = saturate(3.0 * turb(grain, 0, p * 0.75, 1) - 1.0);
    int k = min(int(saturate(f + 0.6 * g - 0.3) * 4.0), 3);
    const half3 c[4] = { half3(0.16, 0.17, 0.24), half3(0.42, 0.44, 0.54),
                         half3(0.70, 0.72, 0.82), half3(0.94, 0.95, 0.98) };
    return half4(c[k], 1);
}

// SVG filters default to linearRGB, so convert the result to sRGB
[[ stitchable ]] half4 tvStatic(float2 pos, half4 color, device const float *T, int n, float freq) {
    float v = saturate(3.0 * turb(T, 0, pos * freq, 1) - 1.0);
    float s = v <= 0.0031308 ? v * 12.92 : 1.055 * pow(v, 1.0 / 2.4) - 0.055;
    return half4(half3(s), 1);
}
