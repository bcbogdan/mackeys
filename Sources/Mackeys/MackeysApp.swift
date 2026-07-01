import MackeysCore
import SwiftUI

@main
struct MackeysApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var appState = MackeysApp.makeAppState()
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

    private static func makeAppState() -> MackeysAppState {
        let configStore = try? ConfigFileStore()
        let permissionService = PermissionService()
        return MackeysAppState(
            configStore: configStore,
            hotkeyRegistry: HotkeyRegistry(backend: CarbonHotkeyBackend()),
            actionRunner: ActionRunner(
                appOpener: OpenAppActionRunner(),
                windowManager: WindowActionRunner(permissionService: permissionService)
            ),
            permissionService: permissionService,
            configFileWatcher: configStore.map { ConfigFileWatcher(configURL: $0.configURL) }
        )
    }
}
