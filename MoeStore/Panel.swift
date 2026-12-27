import SwiftUI

struct Panel: View {
    let size: CGSize, t: Double, css: Double
    @ObservedObject var log = LogStore.shared

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color(red: 12/255, green: 12/255, blue: 18/255)
            Static(table: Noise.s9, freq: 0.7, size: CGSize(width: size.width + 80, height: size.height + 64), time: css)
                .opacity(0.18).offset(x: -10, y: -30)
            swirl(t).frame(width: size.width, height: size.height).opacity(0.85)
                .allowsHitTesting(false)
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(log.lines.indices, id: \.self) { i in
                        Warp(i: i, t: t, amp: 0.3) { color in
                            Text(log.lines[i]).font(.system(size: 14, design: .monospaced)).tracking(-0.5)
                                .foregroundStyle(color)
                                .lineLimit(nil)
                                .fixedSize(horizontal: false, vertical: true)
                                .frame(width: size.width - 36, alignment: .leading)
                                .padding(.bottom, 4)
                        }
                    }
                }
            }
            .defaultScrollAnchor(.bottom)
            .frame(width: size.width - 36, height: size.height - 102, alignment: .topLeading)
            .offset(x: 18, y: 66)
            header.frame(width: size.width, height: 36).offset(y: 15)
            VStack(spacing: 0) {
                Color.white.opacity(0.35).frame(height: 3)
                Color.clear.frame(height: 70)
            }
            .background(.white.opacity(0.09)).frame(width: size.width)
            .offset(y: -120 + (size.height + 164) * css.truncatingRemainder(dividingBy: 4) / 4)
            Scanlines()
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        .clipShape(UnevenRoundedRectangle(topLeadingRadius: 32, topTrailingRadius: 32, style: .circular))
    }

    var header: some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            Warp(i: 0, t: t, shadows: false) { color in
                Circle().trim(from: 0, to: 0.8)
                    .stroke(color, style: StrokeStyle(lineWidth: 2.7, lineCap: .round))
                    .frame(width: 19.5, height: 19.5).frame(width: 26, height: 26)
                    .rotationEffect(.degrees(css * 360))
                    .shadow(color: red.opacity(0.85), radius: 0, x: -3)
                    .shadow(color: cyan.opacity(0.85), radius: 0, x: 3)
            }
                .alignmentGuide(.firstTextBaseline) { $0[.bottom] - 4 }
                .padding(.trailing, 10)
            WarpText(text: "Unbounding...", size: 28, t: t, first: 1)
        }
    }

    // Same 130x225 plasma as the design's <canvas>, run by the `plasma` shader and stretched by the layer
    func swirl(_ t: Double) -> MetalView {
        // wrap the phases here, in Double, so the shader's floats stay precise however long the app runs
        let turn = 2 * Double.pi
        let phases = [1.3, 2.1, 1.7, 0.9, 2.3, 0.8, 1.1].map { Float((t * $0).truncatingRemainder(dividingBy: turn)) }
        let scroll = Float((t * 0.35).truncatingRemainder(dividingBy: 1))
        return MetalView(fragment: "plasma", pixels: CGSize(width: 130, height: 225), uniforms: phases + [scroll])
    }
}

/// Never changes, so SwiftUI can keep the drawing instead of redoing it every frame
private struct Scanlines: View {
    var body: some View {
        Canvas { g, area in
            for y in stride(from: area.height - 1, through: 0, by: -4) {
                g.fill(Path(CGRect(x: 0, y: y, width: area.width, height: 1)), with: .color(.black.opacity(0.4)))
            }
        }
    }
}
