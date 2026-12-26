import SwiftUI

func grotesk(_ s: CGFloat) -> Font { .custom("SpaceGrotesk-Bold", fixedSize: s) }
let red = Color(red: 1, green: 0, blue: 60/255), cyan = Color(red: 0, green: 220/255, blue: 1)
let ink = Color(red: 20/255, green: 21/255, blue: 31/255)

struct Board: View {
    let kind: Int // 0 Phone, 1 click to play, 2 rect
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var playing = false
    @State private var start = Date()
    @State private var playStart = Date()
    @State private var played = 0.0

    init(kind: Int) { self.kind = kind }

    var body: some View {
        TimelineView(.animation(paused: kind != 0 && !playing)) { ctx in
            let elapsed = max(0, ctx.date.timeIntervalSince(start))
            let t = played + (playing ? max(0, ctx.date.timeIntervalSince(playStart)) : 0)
            screen(elapsed: elapsed, t: t, css: reduce ? 0 : t)
        }
        .frame(width: 390, height: 844).clipped()
    }

    func screen(elapsed: Double, t: Double, css: Double) -> some View {
        ZStack(alignment: .topLeading) {
            Fog(time: css, freq: playing ? Fog.frequency(elapsed) : CGPoint(x: 0.003, y: 0.008))
            title(elapsed)
            Button {} label: {
                ZStack(alignment: .topLeading) {
                    Color(white: 34/255)
                    Static(table: Noise.s5, freq: 0.8, size: CGSize(width: 300, height: 100), time: css)
                        .offset(x: -10, y: -22)
                    Group {
                        if kind == 0 {
                            WarpText(text: "Unbound", size: 24, t: elapsed, spacing: 0.96)
                        } else {
                            Text("Unbound").font(grotesk(24)).tracking(0.96).foregroundStyle(.white)
                        }
                    }.frame(width: 220, height: 60)
                }
                .frame(width: 220, height: 60, alignment: .topLeading).clipShape(Capsule())
            }.buttonStyle(.plain).offset(x: 85, y: 490)
            gear.offset(x: 322, y: 20)
            if kind == 2 {
                Panel(t: t, css: css).offset(y: 168)
                dumpLog(t).offset(x: 105, y: 802)
            }
            if kind != 0 { toggle.offset(x: 105, y: 748) }
        }
        .frame(width: 390, height: 844, alignment: .topLeading)
    }

    @ViewBuilder func title(_ e: Double) -> some View {
        VStack(alignment: .trailing, spacing: 0) {
            if kind == 0 {
                WarpText(text: "MoeStore", size: 56, t: e).frame(height: 71.5)
                WarpText(text: "Thank dopamine", size: 18, t: e, stroke: 0.4).frame(height: 23).padding(.trailing, 1.5)
            } else {
                shadowed("MoeStore", 56, .bold, ink, 6).frame(height: 67)
                shadowed("Thank dopamine", 18, .regular, .black, 2).frame(height: 21.5).padding(.trailing, 1.5)
            }
        }
        .fixedSize().frame(width: 390).offset(y: 388)
    }

    // CSS text-shadow: "0 0 blur c, 0 y blur c", each cast by the glyphs only
    func shadowed(_ s: String, _ size: CGFloat, _ w: Font.Weight, _ c: Color, _ r: CGFloat) -> some View {
        let text = Text(s).font(.system(size: size, weight: w))
        return ZStack {
            text.foregroundStyle(c).offset(y: r / 3).blur(radius: r / 3)
            text.foregroundStyle(c).blur(radius: r)
            text.foregroundStyle(.white)
        }
    }

    var gear: some View {
        let icon = Gear().stroke(.white, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
            .frame(width: 30, height: 30)
        return Button {} label: {
            Group {
                if kind == 0 {
                    icon.shadow(color: red, radius: 0, x: -2).shadow(color: cyan, radius: 0, x: 2)
                } else {
                    icon.shadow(color: .black, radius: 2)
                }
            }.frame(width: 48, height: 48).contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityLabel("Settings")
    }

    var toggle: some View {
        Button {
            if playing { played += Date().timeIntervalSince(playStart) } else { playStart = Date() }
            playing.toggle()
        } label: {
            Text(playing ? "Stop animation" : "Play animation").font(.system(size: 16, weight: .bold))
                .foregroundStyle(ink).frame(width: 180, height: 48).background(.white, in: Capsule())
        }.buttonStyle(.plain)
    }

    func dumpLog(_ t: Double) -> some View {
        Button {} label: {
            HStack(spacing: 0) {
                WarpText(text: "Dump", size: 18, t: t)
                Text(" ").font(grotesk(18))
                WarpText(text: "log", size: 18, t: t, first: 4)
            }.frame(width: 180, height: 36).contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
}
