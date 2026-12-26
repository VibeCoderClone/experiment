import SwiftUI
import Dispatch
@main struct MoeStoreApp: App {
    @StateObject private var rootStatus = RootStatus()
    init() { registerFont() }
    var body: some Scene {
        WindowGroup {
            ZStack(alignment: .topTrailing) {
                ZStack(alignment: .bottom) {
                    ContentView()
                    Button("Run Exploit") {
                        DispatchQueue.global(qos: .userInitiated).async {
                            let r = run_exploit_chain()
                            DispatchQueue.main.async {
                                rootStatus.refresh()
                                if r == 0 {
                                    let ok = applyCarrierOverrideAndRespring("ROOT")
                                    rootStatus.present(
                                        title: ok ? "Root + Carrier Override" : "Root OK, Carrier Override Failed",
                                        message: ok
                                            ? "Process is uid 0. Carrier name set to ROOT; respring in progress."
                                            : "Process is uid 0, but the status-bar override could not be written."
                                    )
                                } else {
                                    rootStatus.present(
                                        title: "Exploit Failed",
                                        message: "run_exploit_chain() returned \(r)"
                                    )
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 18).padding(.vertical, 10)
                    .background(Color.black.opacity(0.75))
                    .foregroundStyle(.white)
                    .clipShape(Capsule())
                    .padding(.bottom, 48)
                }
                RootBadge(status: rootStatus)
                    .padding(.top, 12)
                    .padding(.trailing, 16)
            }
            .rootAlert(status: rootStatus)
            .onAppear { rootStatus.refresh() }
        }
    }
}
