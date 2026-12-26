import SwiftUI

@main struct MoeStoreApp: App {
    init() { registerFont() }
    var body: some Scene {
        WindowGroup { DesignCanvas() }
    }
}

/// The HTML file's canvas: all three screens with their names. Tap one to use it full screen.
struct DesignCanvas: View {
    @State private var open: Int?
    private let names = ["Phone", "Phone (click to play)", "Phone (rect)"]

    var body: some View {
        ZStack(alignment: .topLeading) {
            if let i = open {
                GeometryReader { g in
                    Board(kind: i)
                        .scaleEffect(min(g.size.width / 390, g.size.height / 844))
                        .frame(width: g.size.width, height: g.size.height)
                }
                .background(.black).ignoresSafeArea()
                Button { open = nil } label: {
                    Image(systemName: "chevron.left").font(.system(size: 22, weight: .bold))
                        .foregroundStyle(.white).shadow(color: .black, radius: 3)
                        .frame(width: 48, height: 48).contentShape(Rectangle())
                }
                .accessibilityLabel("All screens").padding(.leading, 12)
            } else {
                list
            }
        }
        .statusBarHidden(open != nil)
    }

    private var list: some View {
        GeometryReader { g in
            let s = min(1, (g.size.width - 96) / 390)
            ScrollView {
                VStack(alignment: .leading, spacing: 48) {
                    ForEach(names.indices, id: \.self) { i in
                        VStack(alignment: .leading, spacing: 12) {
                            Text(names[i]).font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Color(red: 107/255, green: 106/255, blue: 104/255))
                            Board(kind: i)
                                .allowsHitTesting(false)
                                .scaleEffect(s)
                                .frame(width: 390 * s, height: 844 * s)
                                .background(Rectangle().fill(.white.shadow(.drop(color: .black.opacity(0.12), radius: 1.5, y: 1))))
                                .contentShape(Rectangle())
                                .onTapGesture { open = i }
                        }
                    }
                }
                .padding(48).frame(maxWidth: .infinity)
            }
        }
        .background(Color(red: 245/255, green: 244/255, blue: 239/255).ignoresSafeArea())
    }
}
