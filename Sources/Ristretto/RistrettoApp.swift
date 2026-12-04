import SwiftUI

@main
struct RistrettoApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra {
            MenuView(state: appDelegate.state)
        } label: {
            MenuBarIcon(state: appDelegate.state)
        }
        .menuBarExtraStyle(.window)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let state = AppState()

    func applicationWillTerminate(_ notification: Notification) {
        state.shutdown()
    }
}

struct MenuBarIcon: View {
    let state: AppState

    var body: some View {
        Image(systemName: state.isActive ? "cup.and.saucer.fill" : "cup.and.saucer")
            .accessibilityLabel(state.isActive ? "Ristretto actif" : "Ristretto inactif")
    }
}
