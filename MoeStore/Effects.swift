import SwiftUI

/// translate + skewX about the centre, with the two hue-cycling hard shadows
/// `content` is given the colour to draw in: tinting at the source avoids a filter pass per copy
struct Warp<Content: View>: View {
    let i: Int, t: Double
    var amp = 1.0, shadows = true
    @ViewBuilder var content: (Color) -> Content
    var body: some View {
        let n = Double(i)
        let x = sin(n * 0.9 - t * 2.1) * 4 * amp
        let y = sin(n * 0.6 + t * 2.7) * 6 * amp
        let k = tan(sin(n * 0.5 + t * 1.7) * 18 * amp * .pi / 180)
        let s = 3 + 3 * sin(n * 0.7 - t * 2.3)
        let h = (n * 30 + t * 90).rounded().truncatingRemainder(dividingBy: 360)
        func color(_ d: Double) -> Color { Color(hue: d / 360, saturation: 0.9, brightness: 1) }
        return ZStack {
            if shadows {
                content(color((h + 180).truncatingRemainder(dividingBy: 360))).offset(x: s)
                content(color(h)).offset(x: -s)
            }
            content(.white)
        }
        .visualEffect { view, p in
            view.transformEffect(CGAffineTransform(a: 1, b: 0, c: k, d: 1, tx: x - k * p.size.height / 2, ty: y))
        }
    }
}

struct WarpText: View {
    let text: String, size: CGFloat, t: Double
    var spacing: CGFloat = 0, stroke: CGFloat = 0, first = 0
    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(text.enumerated()), id: \.offset) { i, c in
                Warp(i: i + first, t: t) { color in
                    let g = Text(String(c)).font(grotesk(size)).foregroundStyle(color)
                    ZStack {
                        if stroke > 0 {
                            ForEach(0..<8, id: \.self) { a in
                                g.offset(x: stroke * cos(Double(a) * .pi / 4), y: stroke * sin(Double(a) * .pi / 4))
                            }
                        }
                        g
                    }
                    .padding(.trailing, spacing)
                }
            }
        }.fixedSize()
    }
}

/// Lattice tables from the SVG feTurbulence reference algorithm
enum Noise {
    static let s3 = table(3), s4 = table(4), s5 = table(5), s9 = table(9), s11 = table(11)
    static func table(_ seed: Int) -> [Float] {
        var s = seed
        func rnd() -> Int { s = s * 16807 % 2147483647; return s }
        var grad: [Float] = []
        for _ in 0..<1024 {
            let x = Float(rnd() % 512 - 256) / 256, y = Float(rnd() % 512 - 256) / 256
            let l = max((x * x + y * y).squareRoot(), 1e-6)
            grad += [x / l, y / l]
        }
        var sel = Array(0..<256)
        for i in stride(from: 255, to: 0, by: -1) { sel.swapAt(i, rnd() % 256) }
        return sel.map(Float.init) + grad
    }
}

struct Fog: View {
    let time: Double, freq: CGPoint
    var body: some View {
        let phase = (time / 22).truncatingRemainder(dividingBy: 2)
        let p = UnitCurve.bezier(startControlPoint: UnitPoint(x: 0.42, y: 0), endControlPoint: UnitPoint(x: 0.58, y: 1))
            .value(at: phase <= 1 ? phase : 2 - phase)
        Rectangle().colorEffect(ShaderLibrary.fog(
            .floatArray(Noise.s11), .floatArray(Noise.s4), .floatArray(Noise.s3),
            .float2(-90 + 180 * p, -60 + 120 * p), .float2(freq.x, freq.y)))
    }
    static func frequency(_ elapsed: Double) -> CGPoint {
        let v = [CGPoint(x: 0.003, y: 0.008), CGPoint(x: 0.004, y: 0.006), CGPoint(x: 0.0025, y: 0.01), CGPoint(x: 0.003, y: 0.008)]
        let u = elapsed.truncatingRemainder(dividingBy: 26) / 26 * 3
        let i = min(Int(u), 2), f = u - Double(i)
        return CGPoint(x: v[i].x + (v[i + 1].x - v[i].x) * f, y: v[i].y + (v[i + 1].y - v[i].y) * f)
    }
}

struct Static: View {
    let table: [Float], freq: Double, size: CGSize, time: Double
    @Environment(\.displayScale) var scale
    var body: some View {
        let steps: [CGSize] = [.zero, .init(width: -37, height: 11), .init(width: -13, height: -17),
                               .init(width: -52, height: -5), .init(width: -24, height: 19)]
        // the noise itself never moves: draw it once, then only shift the layer
        let pixels = CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
        MetalView(fragment: "tvStatic", pixels: pixels, uniforms: [Float(scale), Float(freq)], table: table)
            .frame(width: pixels.width / scale, height: pixels.height / scale)
            .offset(steps[Int(time.truncatingRemainder(dividingBy: 0.4) / 0.08) % 5])
            .allowsHitTesting(false)
    }
}
