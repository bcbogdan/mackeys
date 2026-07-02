import MackeysCore
import SwiftUI

struct ShortcutListView: View {
    let shortcuts: [ShortcutRule]
    let installedApps: [InstalledApp]
    var onEdit: (ShortcutRule) -> Void = { _ in }
    var onDelete: (ShortcutRule) -> Void = { _ in }
    var onToggleEnabled: (ShortcutRule, Bool) -> Void = { _, _ in }

    var body: some View {
        Group {
            if shortcuts.isEmpty {
                emptyState
            } else {
                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(shortcuts) { shortcut in
                            ShortcutRowView(
                                shortcut: shortcut,
                                installedApps: installedApps,
                                onEdit: { onEdit(shortcut) },
                                onDelete: { onDelete(shortcut) },
                                onToggleEnabled: { isEnabled in onToggleEnabled(shortcut, isEnabled) }
                            )
                        }
                    }
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "keyboard.badge.ellipsis")
                .font(.system(size: 32))
                .foregroundStyle(Theme.faintText)

            Text("No shortcuts match")
                .font(.subheadline.weight(.semibold))

            Text("Try a different search, or create one.")
                .font(.caption)
                .foregroundStyle(Theme.dimText)
        }
        .frame(maxWidth: .infinity, minHeight: 160)
        .padding(24)
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.border, style: StrokeStyle(lineWidth: 1, dash: [5, 4])))
    }
}

private struct ShortcutRowView: View {
    let shortcut: ShortcutRule
    let installedApps: [InstalledApp]
    var onEdit: () -> Void
    var onDelete: () -> Void
    var onToggleEnabled: (Bool) -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            HStack(spacing: 4) {
                ForEach(keyParts, id: \.self) { part in
                    Keycap(text: part)
                }
            }
            .frame(width: 128, alignment: .leading)
            .opacity(shortcut.enabled ? 1 : 0.55)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.text)
                    .lineLimit(1)

                HStack(spacing: 5) {
                    Image(systemName: iconName)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(iconColor)
                        .frame(width: 14)

                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.dimText)
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 2) {
                Button(action: onEdit) {
                    Image(systemName: "pencil")
                }
                .buttonStyle(.plain)
                .foregroundStyle(Theme.dimText)
                .frame(width: 28, height: 28)

                Button(role: .destructive, action: onDelete) {
                    Image(systemName: "trash")
                }
                .buttonStyle(.plain)
                .foregroundStyle(Theme.danger)
                .frame(width: 28, height: 28)

                Toggle("", isOn: Binding(get: { shortcut.enabled }, set: onToggleEnabled))
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .scaleEffect(0.72)
                    .frame(width: 42)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Theme.panel, in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.border))
        .opacity(shortcut.enabled ? 1 : 0.55)
    }

    private var keyParts: [String] {
        KeyDisplay.parts(for: shortcut.keys)
    }

    private var title: String {
        ShortcutDisplay.title(for: shortcut, installedApps: installedApps)
    }

    private var subtitle: String {
        ShortcutDisplay.subtitle(for: shortcut)
    }

    private var iconName: String {
        switch shortcut.action {
        case .openApp:
            return "app.dashed"
        case .window:
            return "macwindow"
        case .system:
            return "bolt"
        }
    }

    private var iconColor: Color {
        switch shortcut.action {
        case .openApp:
            return Color(red: 0.50, green: 0.66, blue: 0.88)
        case .window:
            return Color(red: 0.56, green: 0.80, blue: 0.61)
        case .system:
            return Color(red: 0.84, green: 0.57, blue: 0.85)
        }
    }
}

enum ShortcutDisplay {
    static func title(for shortcut: ShortcutRule, installedApps: [InstalledApp]) -> String {
        switch shortcut.action {
        case .openApp(let bundleID):
            return "Open \(appName(bundleID: bundleID, installedApps: installedApps))"
        case .window(let action):
            return "\(windowTitle(action)) window"
        case .system(let action):
            return systemTitle(action)
        }
    }

    static func subtitle(for shortcut: ShortcutRule) -> String {
        switch shortcut.action {
        case .openApp:
            return "Launch application"
        case .window:
            return "Window action"
        case .system:
            return "System action"
        }
    }

    static func category(for shortcut: ShortcutRule) -> ShortcutCategory {
        switch shortcut.action {
        case .openApp:
            return .apps
        case .window:
            return .window
        case .system:
            return .system
        }
    }

    private static func appName(bundleID: String, installedApps: [InstalledApp]) -> String {
        installedApps.first { $0.bundleID == bundleID }?.name ?? bundleID
    }

    private static func windowTitle(_ action: WindowAction) -> String {
        switch action {
        case .maximize:
            return "Maximize"
        case .minimize:
            return "Minimize"
        case .leftHalf:
            return "Left half"
        case .rightHalf:
            return "Right half"
        case .topHalf:
            return "Top half"
        case .bottomHalf:
            return "Bottom half"
        case .center:
            return "Center"
        }
    }

    private static func systemTitle(_ action: SystemAction) -> String {
        switch action {
        case .screenshot:
            return "Take screenshot"
        }
    }
}

enum ShortcutCategory: String, CaseIterable {
    case all
    case apps
    case window
    case system

    var label: String {
        switch self {
        case .all:
            return "All"
        case .apps:
            return "Apps"
        case .window:
            return "Window"
        case .system:
            return "System"
        }
    }
}

enum Theme {
    static let background = Color(red: 0.06, green: 0.07, blue: 0.08)
    static let panel = Color(red: 0.09, green: 0.10, blue: 0.13)
    static let panel2 = Color(red: 0.11, green: 0.12, blue: 0.16)
    static let border = Color(red: 0.16, green: 0.18, blue: 0.22)
    static let text = Color(red: 0.91, green: 0.91, blue: 0.87)
    static let dimText = Color(red: 0.55, green: 0.55, blue: 0.60)
    static let faintText = Color(red: 0.36, green: 0.37, blue: 0.42)
    static let accent = Color(red: 0.95, green: 0.66, blue: 0.23)
    static let danger = Color(red: 0.89, green: 0.34, blue: 0.30)
}
