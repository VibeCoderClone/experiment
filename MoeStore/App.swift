import SwiftUI
import Dispatch

@main
struct MoeStoreApp: App {
    @StateObject private var rootStatus = RootStatus()
    init() { registerFont() }
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(rootStatus)
                .rootAlert(status: rootStatus)
        }
    }
}
