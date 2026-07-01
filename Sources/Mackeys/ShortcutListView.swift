import MackeysCore
import SwiftUI

struct ShortcutListView: View {
    let shortcuts: [ShortcutSummary]

    var body: some View {
        Group {
            if shortcuts.isEmpty {
                emptyState
            } else {
                List(shortcuts) { shortcut in
                    ShortcutRowView(shortcut: shortcut)
                }
                .listStyle(.plain)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "keyboard.badge.ellipsis")
                .font(.system(size: 32))
                .foregroundStyle(.secondary)

            Text("No Shortcuts Yet")
                .font(.subheadline.weight(.semibold))

            Text("Add shortcuts from the plus button or, in a later phase, from your config file.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(24)
    }
}

private struct ShortcutRowView: View {
    let shortcut: ShortcutSummary

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Circle()
                .fill(shortcut.isEnabled ? Color.accentColor : Color.secondary.opacity(0.4))
                .frame(width: 8, height: 8)
                .padding(.top, 5)

            VStack(alignment: .leading, spacing: 4) {
                Text(shortcut.keys)
                    .font(.subheadline.weight(.semibold))

                Text(shortcut.actionDescription)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Text(shortcut.scopeDescription)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 6)
    }
}
