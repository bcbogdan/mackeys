import MackeysCore
import SwiftUI

struct MackeysMenuView: View {
    @EnvironmentObject private var appState: MackeysAppState
    @State private var editor: ShortcutEditorState?
    @State private var searchText = ""
    @State private var selectedCategory: ShortcutCategory = .all
    @State private var installedApps: [InstalledApp] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header

            if let editor {
                ShortcutEditorView(
                    draft: editor.draft,
                    title: editor.title,
                    installedApps: appsForEditor(editor),
                    isNew: editor.replacingID == nil,
                    onCancel: { self.editor = nil },
                    onSave: { rule in save(rule, replacingID: editor.replacingID) }
                )
            }

            controls

            ShortcutListView(
                shortcuts: filteredShortcuts,
                installedApps: installedApps,
                onEdit: { edit($0) },
                onDelete: delete,
                onToggleEnabled: toggleEnabled
            )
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
        .frame(width: 760)
        .background(Theme.background)
        .onAppear {
            installedApps = AppCatalogService().installedApplications()
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Mackeys")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(Theme.text)

                Text("Every shortcut on this machine, in one place.")
                    .font(.system(size: 13.5))
                    .foregroundStyle(Theme.dimText)
            }

            Spacer()

            Button {
                editor = ShortcutEditorState(title: "Add Shortcut", replacingID: nil, draft: .new())
            } label: {
                Label("New shortcut", systemImage: "plus")
            }
            .buttonStyle(.borderedProminent)
            .help("Add shortcut")
        }
    }

    private var controls: some View {
        HStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(Theme.faintText)
                TextField("Search shortcuts...", text: $searchText)
                    .textFieldStyle(.plain)
                    .foregroundStyle(Theme.text)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Theme.panel, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.border))

            HStack(spacing: 4) {
                ForEach(ShortcutCategory.allCases, id: \.self) { category in
                    Button("\(category.label) (\(count(for: category)))") {
                        selectedCategory = category
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(selectedCategory == category ? Theme.text : Theme.dimText)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(selectedCategory == category ? Theme.panel2 : Color.clear, in: RoundedRectangle(cornerRadius: 6))
                }
            }
            .padding(4)
            .background(Theme.panel, in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.border))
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

    private func edit(_ rule: ShortcutRule) {
        editor = ShortcutEditorState(title: "Edit Shortcut", replacingID: rule.id, draft: ShortcutDraft(rule: rule))
    }

    private func delete(_ shortcut: ShortcutRule) {
        do {
            try appState.deleteShortcut(id: shortcut.id)
            if editor?.replacingID == shortcut.id {
                editor = nil
            }
        } catch {
            appState.presentEditorError(error)
        }
    }

    private func toggleEnabled(_ shortcut: ShortcutRule, isEnabled: Bool) {
        do {
            try appState.setShortcutEnabled(id: shortcut.id, isEnabled: isEnabled)
        } catch {
            appState.presentEditorError(error)
        }
    }

    private func save(_ rule: ShortcutRule, replacingID: String?) {
        do {
            try appState.saveShortcut(rule, replacingID: replacingID)
            editor = nil
        } catch {
            appState.presentEditorError(error)
        }
    }

    private var filteredShortcuts: [ShortcutRule] {
        appState.shortcutRules.filter { rule in
            let categoryMatches = selectedCategory == .all || ShortcutDisplay.category(for: rule) == selectedCategory
            guard categoryMatches else { return false }

            let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard !query.isEmpty else { return true }

            return ShortcutDisplay.title(for: rule, installedApps: installedApps).lowercased().contains(query)
                || rule.keys.rawValue.lowercased().contains(query)
                || KeyDisplay.string(for: rule.keys).lowercased().contains(query)
                || rule.id.lowercased().contains(query)
        }
    }

    private func count(for category: ShortcutCategory) -> Int {
        guard category != .all else {
            return appState.shortcutRules.count
        }

        return appState.shortcutRules.filter { ShortcutDisplay.category(for: $0) == category }.count
    }

    private func appsForEditor(_ editor: ShortcutEditorState) -> [InstalledApp] {
        guard let bundleID = editor.draft.selectedBundleID else {
            return installedApps
        }

        if installedApps.contains(where: { $0.bundleID == bundleID }) {
            return installedApps
        }

        return [InstalledApp(name: bundleID, bundleID: bundleID)] + installedApps
    }
}

private struct ShortcutEditorState: Equatable {
    var title: String
    var replacingID: String?
    var draft: ShortcutDraft
}
