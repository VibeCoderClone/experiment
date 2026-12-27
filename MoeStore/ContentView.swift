import SwiftUI
import Dispatch

func grotesk(_ s: CGFloat) -> Font { .custom("SpaceGrotesk-Bold", fixedSize: s) }
let red = Color(red: 1, green: 0, blue: 60/255), cyan = Color(red: 0, green: 220/255, blue: 1)

/// The one screen of the app. Unbound opens the verbose log over it.
struct ContentView: View {
    @EnvironmentObject var rootStatus: RootStatus
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var verbose = false
    @State private var toggled = Date.distantPast // when `verbose` last changed
    @State private var start = Date()

    var body: some View {
        GeometryReader { outer in
            let safe = outer.safeAreaInsets
            GeometryReader { g in
                TimelineView(.animation) { ctx in
                    let t = max(0, ctx.date.timeIntervalSince(start))
                    // 0 = log hidden below the screen, 1 = fully up; eased out over 0.4s
                    let x = reduce ? 1 : min(max(ctx.date.timeIntervalSince(toggled) / 0.4, 0), 1)
                    let eased = 1 - pow(1 - x, 3)
                    screen(g.size, safe, t: t, css: reduce ? 0 : t, up: verbose ? eased : 1 - eased)
                }
            }
            .ignoresSafeArea()
        }
        .statusBarHidden()
    }

    func screen(_ size: CGSize, _ safe: EdgeInsets, t: Double, css: Double, up: Double) -> some View {
        let w = size.width, h = size.height
        let panelTop = max(168, safe.top + 68)
        let slide = (h - panelTop) * (1 - up), covered = up == 1
        return ZStack(alignment: .topLeading) {
            // the open panel is opaque: only draw what still shows above it and around its 32pt corners
            Fog(time: css, freq: Fog.frequency(t)).frame(height: covered ? panelTop + 32 : h)
            if !covered {
                VStack(alignment: .trailing, spacing: 0) {
                    WarpText(text: "MoeStore", size: 56, t: t).frame(height: 71.5)
                    WarpText(text: "Thank dopamine", size: 18, t: t, stroke: 0.4).frame(height: 23).padding(.trailing, 1.5)
                }
                .fixedSize().frame(width: w).offset(y: h / 2 - 34)
                unbound(t: t, css: css).offset(x: w / 2 - 110, y: h / 2 + 68).allowsHitTesting(up == 0)
            }
            gear.offset(x: w - 68, y: max(20, safe.top))
            if verbose || up > 0 {
                Panel(size: CGSize(width: w, height: h - panelTop), t: t, css: css).offset(y: panelTop + slide)
                closeLog(t).offset(x: w / 2 - 90, y: h - 36 - max(6, safe.bottom) + slide)
                    .allowsHitTesting(covered)
            }
        }
        .frame(width: w, height: h, alignment: .topLeading)
    }

    func unbound(t: Double, css: Double) -> some View {
        Button {
            DispatchQueue.global(qos: .userInitiated).async {
                if offsets_are_resolved() == 0 {
                    LogStore.shared.append("[*] fetching kernelcache + resolving offsets...")
                    if !KernelcacheFetcher.fetchAndResolve() {
                        DispatchQueue.main.async {
                            LogStore.shared.append("[!] kernelcache/XPF resolve failed")
                            verbose = true
                            toggled = Date()
                        }
                        return
                    }
                    LogStore.shared.append("[+] offsets resolved")
                }
                LogStore.shared.append("[*] running exploit chain...")
                let r = run_exploit_chain()
                DispatchQueue.main.async {
                    rootStatus.refresh()
                    let msg: String
                    switch r {
                    case 0:    msg = "[+] ROOTED uid=0"
                    case -1:   msg = "[!] clearsword_run failed"
                    case -2:   msg = "[!] cpufamily query failed"
                    case -3:   msg = "[!] unsupported chip"
                    case -10:  msg = "[!] proc_find failed"
                    case -11:  msg = "[!] ucred read failed"
                    case -12:  msg = "[!] ucred write failed (uid!=0)"
                    case -100: msg = "[!] refused: Dopamine markers present"
                    case -101: msg = "[!] refused: offsets unresolved"
                    case -102: msg = "[!] refused: direct map unavailable"
                    default:   msg = "[!] exploit rc=\(r)"
                    }
                    LogStore.shared.append(msg)
                    verbose = true
                    toggled = Date()
                }
            }
        } label: {
            ZStack(alignment: .topLeading) {
                Color(white: 34/255)
                Static(table: Noise.s5, freq: 0.8, size: CGSize(width: 300, height: 100), time: css)
                    .offset(x: -10, y: -22)
                WarpText(text: "Unbound", size: 24, t: t, spacing: 0.96)
                    .frame(width: 220, height: 60)
            }
            .frame(width: 220, height: 60, alignment: .topLeading).clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    var gear: some View {
        Button {} label: {
            Gear().stroke(.white, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                .frame(width: 30, height: 30)
                .shadow(color: red, radius: 0, x: -2).shadow(color: cyan, radius: 0, x: 2)
                .frame(width: 48, height: 48).contentShape(Rectangle())
        }
        .buttonStyle(.plain).accessibilityLabel("Settings")
    }

    func closeLog(_ t: Double) -> some View {
        Button {
            verbose = false
            toggled = Date()
        } label: {
            HStack(spacing: 0) {
                WarpText(text: "Close", size: 18, t: t)
                Text(" ").font(grotesk(18))
                WarpText(text: "log", size: 18, t: t, first: 5)
            }
            .frame(width: 180, height: 36).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
