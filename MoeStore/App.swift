import SwiftUI
import CoreText

@main struct MoeStoreApp: App {
    init() {
        if let u = Bundle.main.url(forResource: "SpaceGrotesk-Bold", withExtension: "ttf") {
            CTFontManagerRegisterFontsForURL(u as CFURL, .process, nil)
        }
    }
    var body: some Scene {
        WindowGroup {
            // Swipe to move between the three boards of the design.
            GeometryReader { g in
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 0) {
                        ForEach(0..<3, id: \.self) { i in
                            Board(kind: i)
                                .scaleEffect(min(g.size.width / 390, g.size.height / 844))
                                .frame(width: g.size.width, height: g.size.height)
                        }
                    }.scrollTargetLayout()
                }.scrollTargetBehavior(.paging)
            }
            .ignoresSafeArea().background(.black).statusBarHidden()
        }
    }
}
