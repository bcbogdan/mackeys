import XCTest
@testable import MackeysCore

final class ShortcutResolverTests: XCTestCase {
    func testGlobalRulesApplyInUnrelatedApps() {
        let rule = shortcut(id: "global", scope: .global(exceptApps: []))
        let resolver = ShortcutResolver(config: config([rule]))

        XCTAssertEqual(resolver.activeRules(for: "com.apple.finder"), [rule])
    }

    func testGlobalRulesDoNotApplyInExceptApps() {
        let rule = shortcut(id: "global", scope: .global(exceptApps: ["com.apple.Terminal"]))
        let resolver = ShortcutResolver(config: config([rule]))

        XCTAssertEqual(resolver.activeRules(for: "com.apple.Terminal"), [])
    }

    func testAppScopedRulesApplyOnlyForListedBundleIDs() {
        let rule = shortcut(id: "terminal", scope: .app(apps: ["com.apple.Terminal"]))
        let resolver = ShortcutResolver(config: config([rule]))

        XCTAssertEqual(resolver.activeRules(for: "com.apple.Terminal"), [rule])
        XCTAssertEqual(resolver.activeRules(for: "com.apple.finder"), [])
    }

    func testDisabledRulesNeverApply() {
        let rule = shortcut(id: "disabled", enabled: false, scope: .global(exceptApps: []))
        let resolver = ShortcutResolver(config: config([rule]))

        XCTAssertEqual(resolver.activeRules(for: "com.apple.finder"), [])
    }

    func testAppScopedRuleBeatsGlobalRuleForSameKey() {
        let global = shortcut(id: "global", keys: key("option+l"), scope: .global(exceptApps: []))
        let app = shortcut(id: "app", keys: key("option+l"), scope: .app(apps: ["com.apple.Terminal"]))
        let resolver = ShortcutResolver(config: config([global, app]))

        XCTAssertEqual(resolver.rule(toExecuteFor: key("option+l"), activeBundleID: "com.apple.Terminal"), app)
    }

    func testConfigOrderBreaksTiesForSamePriorityRules() {
        let first = shortcut(id: "first", keys: key("option+l"), scope: .global(exceptApps: []))
        let second = shortcut(id: "second", keys: key("option+l"), scope: .global(exceptApps: []))
        let resolver = ShortcutResolver(config: config([first, second]))

        XCTAssertEqual(resolver.rule(toExecuteFor: key("option+l"), activeBundleID: "com.apple.finder"), first)
    }

    func testExcludedGlobalKeybindingProducesNoRuleUnlessAnotherRuleApplies() {
        let excludedGlobal = shortcut(
            id: "excluded-global",
            keys: key("option+l"),
            scope: .global(exceptApps: ["com.apple.Terminal"])
        )
        let resolverWithoutTerminalRule = ShortcutResolver(config: config([excludedGlobal]))

        XCTAssertNil(resolverWithoutTerminalRule.rule(toExecuteFor: key("option+l"), activeBundleID: "com.apple.Terminal"))

        let terminalRule = shortcut(
            id: "terminal",
            keys: key("option+l"),
            scope: .app(apps: ["com.apple.Terminal"])
        )
        let resolverWithTerminalRule = ShortcutResolver(config: config([excludedGlobal, terminalRule]))

        XCTAssertEqual(resolverWithTerminalRule.rule(toExecuteFor: key("option+l"), activeBundleID: "com.apple.Terminal"), terminalRule)
    }

    func testActiveKeyChordsAreUniqueWhenRulesShareKeys() {
        let first = shortcut(id: "first", keys: key("option+l"), scope: .global(exceptApps: []))
        let second = shortcut(id: "second", keys: key("option+l"), scope: .global(exceptApps: []))
        let third = shortcut(id: "third", keys: key("cmd+r"), scope: .global(exceptApps: []))
        let resolver = ShortcutResolver(config: config([first, second, third]))

        XCTAssertEqual(resolver.activeKeyChords(for: "com.apple.finder"), [key("option+l"), key("cmd+r")])
    }

    func testNilBundleIDMatchesGlobalRulesButNotAppRules() {
        let global = shortcut(id: "global", scope: .global(exceptApps: []))
        let app = shortcut(id: "app", scope: .app(apps: ["com.apple.Terminal"]))
        let resolver = ShortcutResolver(config: config([global, app]))

        XCTAssertEqual(resolver.activeRules(for: nil), [global])
    }
}

private func config(_ shortcuts: [ShortcutRule]) -> MackeysConfig {
    MackeysConfig(version: 1, shortcuts: shortcuts)
}

private func shortcut(
    id: String,
    enabled: Bool = true,
    keys: KeyChord = key("option+l"),
    scope: ShortcutScope,
    action: ShortcutAction = .openApp(bundleId: "com.linear")
) -> ShortcutRule {
    ShortcutRule(id: id, enabled: enabled, keys: keys, scope: scope, action: action)
}

private func key(_ string: String) -> KeyChord {
    try! KeyChord(string)
}
