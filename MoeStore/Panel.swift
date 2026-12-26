import SwiftUI

struct Panel: View {
    let size: CGSize, t: Double, css: Double
    let lines = ["[*] MoeStore v1.0 starting", "[*] device: detecting...", "[+] device found",
        "[*] checking environment", "[+] environment ok", "[*] preparing payload", "[*] mounting filesystem",
        "[+] filesystem mounted", "[*] loading tweaks", "[*] patching preferences",
        "[+] preferences patched", "[*] respringing soon..."]

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color(red: 12/255, green: 12/255, blue: 18/255)
            Static(table: Noise.s9, freq: 0.7, size: CGSize(width: size.width + 80, height: size.height + 64), time: css)
                .opacity(0.18).offset(x: -10, y: -30)
            if let image = swirl(t) {
                Image(decorative: image, scale: 1).resizable().interpolation(.medium)
                    .frame(width: size.width, height: size.height).opacity(0.85)
            }
            VStack(alignment: .leading, spacing: 0) {
                ForEach(lines.indices, id: \.self) { i in
                    Text(lines[i]).font(.system(size: 14, design: .monospaced)).tracking(-0.5)
                        .foregroundStyle(.white).fixedSize()
                        .frame(width: size.width - 36, height: 17, alignment: .leading)
                        .modifier(Warp(i: i, t: t, amp: 0.3))
                }
            }.offset(x: 18, y: 66)
            header.frame(width: size.width, height: 36).offset(y: 15)
            VStack(spacing: 0) {
                Color.white.opacity(0.35).frame(height: 3)
                Color.clear.frame(height: 70)
            }
            .background(.white.opacity(0.09)).frame(width: size.width)
            .offset(y: -120 + (size.height + 164) * css.truncatingRemainder(dividingBy: 4) / 4)
            Canvas { g, area in
                for y in stride(from: area.height - 1, through: 0, by: -4) {
                    g.fill(Path(CGRect(x: 0, y: y, width: area.width, height: 1)), with: .color(.black.opacity(0.4)))
                }
            }
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        .clipShape(UnevenRoundedRectangle(topLeadingRadius: 32, topTrailingRadius: 32, style: .circular))
    }

    var header: some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            Circle().trim(from: 0, to: 0.8)
                .stroke(.white, style: StrokeStyle(lineWidth: 2.7, lineCap: .round))
                .frame(width: 19.5, height: 19.5).frame(width: 26, height: 26)
                .rotationEffect(.degrees(css * 360))
                .shadow(color: red.opacity(0.85), radius: 0, x: -3)
                .shadow(color: cyan.opacity(0.85), radius: 0, x: 3)
                .modifier(Warp(i: 0, t: t, shadows: false))
                .alignmentGuide(.firstTextBaseline) { $0[.bottom] - 4 }
                .padding(.trailing, 10)
            WarpText(text: "Unbounding...", size: 28, t: t, first: 1)
        }
    }

    // Same 130x225 plasma as the design's <canvas>
    func swirl(_ t: Double) -> CGImage? {
        let w = 130, h = 225
        var d = [UInt8](repeating: 255, count: w * h * 4)
        var k = 0
        for y in 0..<h {
            for x in 0..<w {
                let X = Double(x), Y = Double(y)
                let u: Double = X + 16 * sin(Y * 0.041 + t * 1.3) + 9 * sin((X + Y) * 0.027 - t * 2.1)
                let v: Double = Y + 18 * sin(X * 0.047 - t * 1.7) + 8 * sin((X - Y) * 0.033 + t * 0.9)
                let r = hypot(u - 38, v - 80)
                let pull: Double = 4.2 * exp(-r / 70) * (1 + 0.25 * sin(t * 2.3))
                let f: Double = r * 0.075 * exp(-r / 130) + pull + 0.55 * sin(u * 0.031 + t * 0.8)
                    + 0.55 * sin(v * 0.023 - t * 1.1) - t * 0.35
                for c in 0..<3 {
                    let p = 0.5 + 0.5 * cos(2 * .pi * (f - Double(c) / 3))
                    d[k + c] = UInt8((20 + 235 * min(1, p * p * 1.5)).rounded())
                }
                k += 4
            }
        }
        guard let provider = CGDataProvider(data: Data(d) as CFData) else { return nil }
        return CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
            provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
    }
}
