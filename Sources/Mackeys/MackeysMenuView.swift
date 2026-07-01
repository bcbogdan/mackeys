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

            if let statusMessage = appState.statusMessage {
                Text(statusMessage)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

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

    private var footer: some View {
        HStack {
            Button("Reload") {}
                .disabled(true)
                .help("Config reload arrives in Phase 2")

            Button("Reveal Config") {}
                .disabled(true)
                .help("Config file support arrives in Phase 2")

            Spacer()

            Button("Quit") {
                NSApp.terminate(nil)
            }
        }
        .font(.caption)
    }
}
