import MackeysCore
import SwiftUI

struct ShortcutEditorView: View {
    @State var draft: ShortcutDraft
    let title: String
    let installedApps: [InstalledApp]
    let isNew: Bool
    var onCancel: () -> Void
    var onSave: (ShortcutRule) -> Void

    @State private var validationMessage: String?
    @State private var isRecording = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title)
                    .font(.headline)

                Spacer()

                Button("Cancel", action: onCancel)
            }

            Toggle("Enabled", isOn: $draft.enabled)

            VStack(alignment: .leading, spacing: 4) {
                Text("Name")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                Text(draft.generatedTitle(installedApps: installedApps))
                    .font(.subheadline.weight(.semibold))
            }

            keyRecorder

            Picker("Scope", selection: $draft.scopeKind) {
                Text("Global").tag(ShortcutDraft.ScopeKind.global)
                Text("App-specific").tag(ShortcutDraft.ScopeKind.app)
            }
            .pickerStyle(.segmented)

            if draft.scopeKind == .global {
                TextField("Except apps, comma-separated bundle IDs", text: $draft.exceptApps)
                    .textFieldStyle(.roundedBorder)
            } else {
                TextField("Apps, comma-separated bundle IDs", text: $draft.apps)
                    .textFieldStyle(.roundedBorder)
            }

            Picker("Action", selection: $draft.actionKind) {
                Text("Open App").tag(ShortcutDraft.ActionKind.openApp)
                Text("Window").tag(ShortcutDraft.ActionKind.window)
                Text("System").tag(ShortcutDraft.ActionKind.system)
            }
            .pickerStyle(.segmented)

            switch draft.actionKind {
            case .openApp:
                Picker("App", selection: $draft.bundleID) {
                    ForEach(installedApps) { app in
                        Text(app.name).tag(app.bundleID)
                    }
                }
            case .window:
                Picker("Window Action", selection: $draft.windowAction) {
                    ForEach(WindowAction.allCases, id: \.self) { action in
                        Text(action.rawValue).tag(action)
                    }
                }
            case .system:
                Picker("System Action", selection: $draft.systemAction) {
                    ForEach(SystemAction.allCases, id: \.self) { action in
                        Text(action.rawValue).tag(action)
                    }
                }
            }

            if let validationMessage {
                Text(validationMessage)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack {
                Spacer()

                Button("Save") {
                    save()
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(12)
        .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
        .onChange(of: draft.actionKind) { _ in updateGeneratedIDIfNeeded() }
        .onChange(of: draft.bundleID) { _ in updateGeneratedIDIfNeeded() }
        .onChange(of: draft.windowAction) { _ in updateGeneratedIDIfNeeded() }
        .onAppear {
            if draft.bundleID.isEmpty {
                draft.bundleID = installedApps.first?.bundleID ?? ""
            }
            updateGeneratedIDIfNeeded()
        }
    }

    private var keyRecorder: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Key combo")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            HStack(spacing: 10) {
                HStack(spacing: 5) {
                    if let keyChord = try? KeyChord(draft.keys) {
                        ForEach(KeyDisplay.parts(for: keyChord), id: \.self) { part in
                            Keycap(text: part)
                        }
                    } else {
                        Text(isRecording ? "Press your key combo..." : "No keys recorded yet")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Button(isRecording ? "Stop" : "Record") {
                    isRecording.toggle()
                }
                .buttonStyle(.bordered)
            }
            .padding(10)
            .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isRecording ? Color.orange.opacity(0.8) : Color.secondary.opacity(0.25), style: StrokeStyle(lineWidth: 1, dash: isRecording ? [] : [4, 3]))
            )
            .background(
                KeyRecorderView(isRecording: $isRecording) { keyChord in
                    draft.keys = keyChord.rawValue
                    isRecording = false
                }
                .frame(width: 0, height: 0)
            )
        }
    }

    private func save() {
        do {
            updateGeneratedIDIfNeeded()
            onSave(try draft.rule())
        } catch {
            validationMessage = error.localizedDescription
        }
    }

    private func updateGeneratedIDIfNeeded() {
        guard isNew else {
            return
        }

        draft.id = draft.generatedID(installedApps: installedApps)
    }
}

struct ShortcutDraft: Equatable {
    enum ScopeKind: Hashable {
        case global
        case app
    }

    enum ActionKind: Hashable {
        case openApp
        case window
        case system
    }

    var id: String = ""
    var enabled = true
    var keys: String = ""
    var scopeKind: ScopeKind = .global
    var exceptApps: String = ""
    var apps: String = ""
    var actionKind: ActionKind = .openApp
    var bundleID: String = ""
    var windowAction: WindowAction = .maximize
    var systemAction: SystemAction = .screenshot

    static func new() -> ShortcutDraft {
        ShortcutDraft(id: "open-app", keys: "", bundleID: "")
    }

    init(rule: ShortcutRule) {
        id = rule.id
        enabled = rule.enabled
        keys = rule.keys.rawValue

        switch rule.scope {
        case .global(let exceptApps):
            scopeKind = .global
            self.exceptApps = exceptApps.joined(separator: ", ")
        case .app(let apps):
            scopeKind = .app
            self.apps = apps.joined(separator: ", ")
        }

        switch rule.action {
        case .openApp(let bundleID):
            actionKind = .openApp
            self.bundleID = bundleID
        case .window(let windowAction):
            actionKind = .window
            self.windowAction = windowAction
        case .system(let systemAction):
            actionKind = .system
            self.systemAction = systemAction
        }
    }

    init(
        id: String = "",
        enabled: Bool = true,
        keys: String = "",
        scopeKind: ScopeKind = .global,
        exceptApps: String = "",
        apps: String = "",
        actionKind: ActionKind = .openApp,
        bundleID: String = "",
        windowAction: WindowAction = .maximize,
        systemAction: SystemAction = .screenshot
    ) {
        self.id = id
        self.enabled = enabled
        self.keys = keys
        self.scopeKind = scopeKind
        self.exceptApps = exceptApps
        self.apps = apps
        self.actionKind = actionKind
        self.bundleID = bundleID
        self.windowAction = windowAction
        self.systemAction = systemAction
    }

    func rule() throws -> ShortcutRule {
        let trimmedID = id.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedID.isEmpty else {
            throw ShortcutDraftError.emptyID
        }

        let scope: ShortcutScope = switch scopeKind {
        case .global:
            .global(exceptApps: Self.list(from: exceptApps))
        case .app:
            .app(apps: Self.list(from: apps))
        }

        let action: ShortcutAction = switch actionKind {
        case .openApp:
            .openApp(bundleId: bundleID.trimmingCharacters(in: .whitespacesAndNewlines))
        case .window:
            .window(windowAction)
        case .system:
            .system(systemAction)
        }

        return ShortcutRule(
            id: trimmedID,
            enabled: enabled,
            keys: try KeyChord(keys),
            scope: scope,
            action: action
        )
    }

    private static func list(from string: String) -> [String] {
        string
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    func generatedTitle(installedApps: [InstalledApp]) -> String {
        switch actionKind {
        case .openApp:
            return "Open \(appName(installedApps: installedApps))"
        case .window:
            return "\(windowAction.humanTitle) window"
        case .system:
            return systemAction.humanTitle
        }
    }

    func generatedID(installedApps: [InstalledApp]) -> String {
        generatedTitle(installedApps: installedApps)
            .lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
            .joined(separator: "-")
    }

    var selectedBundleID: String? {
        guard actionKind == .openApp, !bundleID.isEmpty else {
            return nil
        }

        return bundleID
    }

    private func appName(installedApps: [InstalledApp]) -> String {
        installedApps.first { $0.bundleID == bundleID }?.name ?? bundleID
    }
}

private extension WindowAction {
    var humanTitle: String {
        switch self {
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
}

private extension SystemAction {
    var humanTitle: String {
        switch self {
        case .screenshot:
            return "Take screenshot"
        }
    }
}

struct Keycap: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 12, weight: .medium, design: .monospaced))
            .foregroundStyle(.primary)
            .frame(minWidth: 28, minHeight: 26)
            .padding(.horizontal, 6)
            .background(
                LinearGradient(colors: [Color.white.opacity(0.13), Color.white.opacity(0.06)], startPoint: .top, endPoint: .bottom),
                in: RoundedRectangle(cornerRadius: 6)
            )
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.white.opacity(0.12)))
            .shadow(color: .black.opacity(0.35), radius: 0, x: 0, y: 2)
    }
}

enum ShortcutDraftError: LocalizedError, Equatable {
    case emptyID

    var errorDescription: String? {
        switch self {
        case .emptyID:
            return "Shortcut ID cannot be empty."
        }
    }
}
