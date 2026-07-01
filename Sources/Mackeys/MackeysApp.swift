import MackeysCore
import SwiftUI

@main
struct MackeysApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var appState = MackeysAppState(configStore: try? ConfigFileStore())

    var body: some Scene {
        MenuBarExtra("Mackeys", systemImage: "keyboard") {
            MackeysMenuView()
                .environmentObject(appState)
        }
        .menuBarExtraStyle(.window)
    }
}
