import MackeysCore
import SwiftUI

@main
struct MackeysApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var appState = MackeysAppState(configStore: try? ConfigFileStore())
    @StateObject private var activeApplicationMonitor = ActiveApplicationMonitor()

    var body: some Scene {
        MenuBarExtra("Mackeys", systemImage: "keyboard") {
            MackeysMenuView()
                .environmentObject(appState)
                .onReceive(activeApplicationMonitor.$activeBundleID) { bundleID in
                    appState.activeApplicationDidChange(to: bundleID)
                }
        }
        .menuBarExtraStyle(.window)
    }
}
