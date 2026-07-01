import MackeysCore
import SwiftUI

struct MackeysMenuView: View {
    @EnvironmentObject private var appState: MackeysAppState

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header

            Divider()

            ShortcutListView(shortcuts: appState.shortcuts)
                .frame(maxWidth: .infinity, minHeight: 180)

            if let configErrorMessage = appState.configErrorMessage {
                Text(configErrorMessage)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let statusMessage = appState.statusMessage {
                Text(statusMessage)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if let actionErrorMessage = appState.actionErrorMessage {
                Text(actionErrorMessage)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if !appState.hotkeyRegistrationFailures.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(appState.hotkeyRegistrationFailures) { failure in
                        Text("Hotkey warning: \(failure.message)")
                            .font(.footnote)
                            .foregroundStyle(.orange)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            activeApplication

            permissionStatus

            footer
        }
        .padding(16)
        .frame(width: 360)
    }

    private var header: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Mackeys")
                    .font(.headline)

                Text("Keyboard shortcuts for macOS actions")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button {
                appState.beginAddingShortcut()
            } label: {
                Image(systemName: "plus")
            }
            .buttonStyle(.borderedProminent)
            .help("Add shortcut")
        }
    }

    private var activeApplication: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("Active App")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)

            Text(appState.activeBundleID ?? "Unknown bundle ID")
                .font(.caption.monospaced())
                .lineLimit(1)
                .truncationMode(.middle)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var permissionStatus: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(appState.isAccessibilityPermissionGranted ? Color.green : Color.orange)
                .frame(width: 8, height: 8)

            Text(appState.isAccessibilityPermissionGranted ? "Accessibility granted" : "Accessibility needed for window actions")
                .font(.caption)
                .foregroundStyle(.secondary)

            Spacer()

            if !appState.isAccessibilityPermissionGranted {
                Button("Grant") {
                    appState.requestAccessibilityPermission()
                }
                .font(.caption)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var footer: some View {
        HStack {
            Button("Reload") {
                appState.reloadConfig()
            }
            .help("Reload config")

            Button("Reveal Config") {
                revealConfig()
            }
            .disabled(appState.configPath == nil)
            .help("Reveal config in Finder")

            Spacer()

            Button("Quit") {
                NSApp.terminate(nil)
            }
        }
        .font(.caption)
    }

    private func revealConfig() {
        guard let configPath = appState.configPath else {
            return
        }

        NSWorkspace.shared.activateFileViewerSelecting([URL(filePath: configPath)])
    }
}
