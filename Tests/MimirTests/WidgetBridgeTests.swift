import XCTest
@testable import Mimir
import MimirShared

/// `WidgetBridge.makePayload` flattens the app's `[ServiceStatus]` into the widget DTO's 5-hour
/// windows: Antigravity tags its model rows with `.session`, while Claude/Codex carry the
/// account-level session percent. These tests pin that mapping.
final class WidgetBridgeTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_700_000_000)

    func testClaudeFiveHourFromAccountSession() {
        let claude = ServiceStatus(
            name: "Claude", iconName: "claude",
            sessionResetAt: now.addingTimeInterval(600), weeklyResetAt: now.addingTimeInterval(86_400),
            sessionRemainingPercent: 9, weeklyRemainingPercent: 11,
            models: [ModelStatus(name: "Sonnet", remainingPercent: 82, resetAt: now, window: nil)],
            isAvailable: true, statusNote: nil)

        let p = WidgetBridge.makePayload([claude], generatedAt: now).providers.first!
        // 5h is the account session percent; non-session models (Sonnet) don't pollute it.
        XCTAssertEqual(p.fiveHour.map(\.label), ["Claude"])
        XCTAssertEqual(p.fiveHour.first?.percent, 9)
        // The account weekly is carried alongside the session, gating the lockout/7g line.
        XCTAssertEqual(p.fiveHour.first?.weeklyPercent, 11)
        XCTAssertEqual(p.fiveHour.first?.weeklyResetAt, now.addingTimeInterval(86_400))
    }

    func testAntigravityFiveHourFromSessionModels() {
        let ag = ServiceStatus(
            name: "Antigravity", iconName: "antigravity",
            sessionResetAt: now, weeklyResetAt: nil,
            sessionRemainingPercent: nil, weeklyRemainingPercent: nil,
            models: [ModelStatus(name: "Gemini", remainingPercent: 100, resetAt: now, window: .session),
                     ModelStatus(name: "Claude", remainingPercent: 44, resetAt: now, window: .session),
                     ModelStatus(name: "Gemini", remainingPercent: 88, resetAt: now, window: .weekly)],
            isAvailable: true, statusNote: nil)

        let p = WidgetBridge.makePayload([ag], generatedAt: now).providers.first!
        // Only `.session` rows become 5h windows; `.weekly` rows are excluded.
        XCTAssertEqual(p.fiveHour.map(\.label), ["Gemini", "Claude"])
        XCTAssertEqual(p.fiveHour.map(\.percent), [100, 44])
        // Each session is paired to its own weekly by name: Gemini → 88; Claude has no weekly → nil.
        XCTAssertEqual(p.fiveHour.map(\.weeklyPercent), [88, nil])
    }

    /// A weekly cap at 0% gates its session: like the popover, the widget shows no pace for it
    /// (no tone, no ideal arrow, no note), even mid-window where a red pace would otherwise show.
    func testExhaustedWeeklyGatesSessionWithoutPace() {
        let ag = ServiceStatus(
            name: "Antigravity", iconName: "antigravity",
            sessionResetAt: nil, weeklyResetAt: nil,
            sessionRemainingPercent: nil, weeklyRemainingPercent: nil,
            models: [ModelStatus(name: "Gemini", remainingPercent: 100, resetAt: now.addingTimeInterval(3600),
                                 window: .session),
                     ModelStatus(name: "Gemini", remainingPercent: 0, resetAt: now.addingTimeInterval(3.5 * 86_400),
                                 window: .weekly)],
            isAvailable: true, statusNote: nil)

        let m = WidgetBridge.makePayload([ag], generatedAt: now).providers[0].fiveHour[0]
        XCTAssertEqual(m.weeklyPercent, 0)
        XCTAssertNil(m.tone)
        XCTAssertNil(m.idealPercent)
        XCTAssertNil(m.note)
    }

    /// Codex since OpenAI's July 2026 5-hour removal: no session reading, only a weekly one. The widget
    /// falls back to the weekly quota as the headline metric (tagged `isWeekly`) instead of dropping the
    /// row, so the "7g" pill and real binding limit still render.
    func testCodexWeeklyFallbackWhenNoFiveHour() {
        let codex = ServiceStatus(
            name: "Codex", iconName: "codex",
            sessionResetAt: nil, weeklyResetAt: now.addingTimeInterval(86_400),
            sessionRemainingPercent: nil, weeklyRemainingPercent: 72,
            models: [], isAvailable: true, statusNote: nil)

        let p = WidgetBridge.makePayload([codex], generatedAt: now).providers.first!
        XCTAssertEqual(p.fiveHour.count, 1)
        let m = p.fiveHour.first!
        XCTAssertTrue(m.isWeekly)                                   // labelled as the weekly window
        XCTAssertEqual(m.percent, 72)                              // headline = weekly percent
        XCTAssertEqual(m.resetAt, now.addingTimeInterval(86_400))  // and the weekly reset
        XCTAssertEqual(m.weeklyPercent, 72)
    }

    /// The weekly window's real length reaches the widget, so a ~30-day Go-plan window renders a "30d"
    /// pill instead of the hardcoded "7d" the widget used to print for anything longer than a session.
    func testWeeklyWindowLengthReachesWidget() {
        let codex = ServiceStatus(
            name: "Codex", iconName: "codex",
            sessionResetAt: nil, weeklyResetAt: now.addingTimeInterval(86_400),
            sessionRemainingPercent: nil, weeklyRemainingPercent: 72,
            weeklyWindowSeconds: 2_592_000,
            models: [], isAvailable: true, statusNote: nil)

        let m = WidgetBridge.makePayload([codex], generatedAt: now).providers.first!.fiveHour.first!
        XCTAssertTrue(m.isWeekly)
        XCTAssertEqual(m.windowSeconds, 2_592_000)
        XCTAssertEqual(quotaWindowDays(m.windowSeconds), 30)
    }

    /// A payload written by an older app version has no `windowSeconds` key — it must still decode
    /// (nil, so the widget keeps its plain weekly pill) rather than blanking the widget post-update.
    func testOlderPayloadWithoutWindowSecondsStillDecodes() throws {
        let json = Data("""
        {"label":"Codex","percent":72,"isWeekly":true}
        """.utf8)
        let m = try JSONDecoder().decode(WindowMetric.self, from: json)
        XCTAssertEqual(m.percent, 72)
        XCTAssertTrue(m.isWeekly)
        XCTAssertNil(m.windowSeconds)
        XCTAssertNil(m.tone)
        XCTAssertNil(m.idealPercent)
        XCTAssertNil(m.note)
        XCTAssertEqual(m.chips, [])
    }

    func testPaceFieldsRoundTripAndLegacyPayload() throws {
        let metric = WindowMetric(label: "Codex", percent: 30, resetAt: now,
                                  isWeekly: true, tone: .red, idealPercent: 50,
                                  note: "≈2 days without quota")
        let payload = WidgetPayload(generatedAt: now, providers: [
            ProviderPayload(name: "Codex", iconName: "codex", isAvailable: true, fiveHour: [metric])
        ])
        let decoded = try JSONDecoder().decode(WidgetPayload.self, from: JSONEncoder().encode(payload))
        XCTAssertEqual(decoded.providers[0].fiveHour[0], metric)

        let legacyJSON = #"{"generatedAt":0,"providers":[{"name":"Codex","iconName":"codex","isAvailable":true,"fiveHour":[{"label":"Codex","percent":30}]}]}"#
        let legacy = try JSONDecoder().decode(WidgetPayload.self, from: Data(legacyJSON.utf8))
            .providers[0].fiveHour[0]
        XCTAssertNil(legacy.tone)
        XCTAssertNil(legacy.idealPercent)
        XCTAssertNil(legacy.note)
    }

    func testLongWindowPaceToneMappingAndExclusions() {
        let week: TimeInterval = 7 * 86_400
        func metric(_ remaining: Int, elapsed: TimeInterval = 3.5 * 86_400,
                    stale: Bool = false, session: Int? = nil) -> WindowMetric {
            let svc = ServiceStatus(name: "Codex", iconName: "codex",
                                    sessionResetAt: session == nil ? nil : now.addingTimeInterval(3600),
                                    weeklyResetAt: now.addingTimeInterval(week - elapsed),
                                    sessionRemainingPercent: session, weeklyRemainingPercent: remaining,
                                    models: [], isAvailable: true, statusNote: nil, isStale: stale)
            return WidgetBridge.makePayload([svc], generatedAt: now).providers[0].fiveHour[0]
        }

        let green = metric(80)
        XCTAssertEqual(green.tone, .green)
        XCTAssertEqual(green.idealPercent, 50)
        XCTAssertNil(green.note)

        let amber = metric(45)
        XCTAssertEqual(amber.tone, .amber)
        XCTAssertNil(amber.note)

        let red = metric(30)
        XCTAssertEqual(red.tone, .red)
        XCTAssertNotNil(red.note)
        XCTAssertEqual(red.idealPercent, 50)

        let paired = metric(30, session: 90)
        XCTAssertFalse(paired.isWeekly)
        XCTAssertEqual(paired.percent, 90) // 5h remains a static-threshold face
        XCTAssertEqual(paired.tone, .red)  // its paired long bar carries the pace

        let early = metric(30, elapsed: 12 * 3600)
        XCTAssertNil(early.tone)
        XCTAssertNil(early.idealPercent)
        XCTAssertNil(early.note)

        let stale = metric(30, stale: true)
        XCTAssertNil(stale.tone)
        XCTAssertNil(stale.idealPercent)
        XCTAssertNil(stale.note)
    }

    /// A service with neither a session nor a weekly reading produces no metric (dropped, not a zero row).
    func testNoWindowsProducesNoMetric() {
        let codex = ServiceStatus(
            name: "Codex", iconName: "codex", sessionResetAt: nil, weeklyResetAt: nil,
            sessionRemainingPercent: nil, weeklyRemainingPercent: nil,
            models: [], isAvailable: true, statusNote: nil)
        let p = WidgetBridge.makePayload([codex], generatedAt: now).providers.first!
        XCTAssertTrue(p.fiveHour.isEmpty)
    }

    func testOrderFollowsServiceDisplayOrderAndStaleCounts() {
        let codex = ServiceStatus(name: "Codex", iconName: "codex", sessionResetAt: now, weeklyResetAt: now,
                                  sessionRemainingPercent: 99, weeklyRemainingPercent: 71, models: [],
                                  isAvailable: true, statusNote: nil)
        let claude = ServiceStatus(name: "Claude", iconName: "claude", sessionResetAt: now, weeklyResetAt: now,
                                   sessionRemainingPercent: 9, weeklyRemainingPercent: 11, models: [],
                                   isAvailable: false, statusNote: nil, isStale: true)
        // Passed Codex-first, but display order is Claude, Codex, Antigravity.
        let providers = WidgetBridge.makePayload([codex, claude], generatedAt: now).providers
        XCTAssertEqual(providers.map(\.name), ["Claude", "Codex"])
        XCTAssertTrue(providers[0].isAvailable)   // stale still surfaces (matches popover/menu-bar rule)
    }

    /// The reload guard skips work when nothing moved: identical services yield Equatable-equal
    /// `providers` (despite a different generatedAt), and a percent change breaks that equality.
    func testProvidersEqualityDrivesReloadGuard() {
        let svc = { (pct: Int) in
            ServiceStatus(name: "Claude", iconName: "claude", sessionResetAt: self.now, weeklyResetAt: self.now,
                          sessionRemainingPercent: pct, weeklyRemainingPercent: 50, models: [],
                          isAvailable: true, statusNote: nil)
        }
        let a = WidgetBridge.makePayload([svc(40)], generatedAt: now).providers
        let b = WidgetBridge.makePayload([svc(40)], generatedAt: now.addingTimeInterval(60)).providers
        let c = WidgetBridge.makePayload([svc(41)], generatedAt: now).providers
        XCTAssertEqual(a, b)      // same data, later timestamp → no reload
        XCTAssertNotEqual(a, c)   // percent moved → reload
    }

    /// The reload throttle: structural changes (availability/unavailable flip) poke immediately;
    /// %-only drift waits for the throttle so WidgetKit's reload budget isn't burned on every tick.
    func testShouldReloadStructuralBypassesThrottle() {
        let t = WidgetBridge.reloadThrottle
        func prov(_ pct: Int, available: Bool = true, unavailable: Bool = false) -> [ProviderPayload] {
            [ProviderPayload(name: "Claude", iconName: "claude", isAvailable: available,
                             fiveHour: [WindowMetric(label: "Claude", percent: pct, resetAt: now)],
                             unavailable: unavailable)]
        }
        // First poke ever (no lastReload) → reload.
        XCTAssertTrue(WidgetBridge.shouldReload(previous: nil, next: prov(50), lastReload: nil, now: now, throttle: t))
        // %-only change inside the throttle window → wait.
        XCTAssertFalse(WidgetBridge.shouldReload(previous: prov(50), next: prov(49),
                                                 lastReload: now, now: now.addingTimeInterval(60), throttle: t))
        // %-only change after the throttle elapsed → reload.
        XCTAssertTrue(WidgetBridge.shouldReload(previous: prov(50), next: prov(49),
                                                lastReload: now, now: now.addingTimeInterval(t + 1), throttle: t))
        // Availability flip inside the window → reload now (structural).
        XCTAssertTrue(WidgetBridge.shouldReload(previous: prov(50), next: prov(50, available: false),
                                                lastReload: now, now: now.addingTimeInterval(60), throttle: t))
        // Unavailable flip inside the window → reload now (structural).
        XCTAssertTrue(WidgetBridge.shouldReload(previous: prov(50), next: prov(50, unavailable: true),
                                                lastReload: now, now: now.addingTimeInterval(60), throttle: t))
    }

    /// Antigravity's "Claude" family and Claude Code's card share a label; the picker id tells them
    /// apart, and an id saved before 3.1 (label only, or the old "Claude/GPT") still finds its window.
    func testPickerIdSeparatesSameLabelAcrossProviders() {
        let antigravity = ProviderPayload.optionID(provider: "Antigravity", label: "Claude")
        XCTAssertTrue(ProviderPayload.option(antigravity, matches: "Antigravity", label: "Claude"))
        XCTAssertFalse(ProviderPayload.option(antigravity, matches: "Claude", label: "Claude"))
        XCTAssertTrue(ProviderPayload.option("Claude/GPT", matches: "Antigravity", label: "Claude"))
        XCTAssertFalse(ProviderPayload.option("Claude/GPT", matches: "Claude", label: "Claude"))
        XCTAssertTrue(ProviderPayload.option("Gemini", matches: "Antigravity", label: "Gemini"))
    }

    /// Codex's Luna Reserve carries a session row of its own; the widget still shows Codex's session.
    func testExtraQuotaSessionDoesNotReplaceAccountSession() {
        let codex = ServiceStatus(
            name: "Codex", iconName: "codex",
            sessionResetAt: now, weeklyResetAt: now, sessionRemainingPercent: 70, weeklyRemainingPercent: 40,
            models: [ModelStatus(name: "Luna Reserve", remainingPercent: 10, resetAt: now, window: .session,
                                 groupLabel: LiveUsageDataSource.codexExtraLimitGroup)],
            isAvailable: true, statusNote: nil)
        XCTAssertEqual(codex.sessionWindows.map(\.label), ["Codex"])
        XCTAssertEqual(codex.sessionWindows.first?.sessionPercent, 70)
    }

    /// Claude.app's last-known card comes back only while it provably names another organization.
    /// A snapshot saved without one, or of the CLI's own, was the picker's second "Claude · Team"
    /// with no e-mail, showing the first one's numbers.
    func testClaudeDesktopSnapshotOnlyForAnotherOrganization() {
        func desktop(org: String?) -> ServiceStatus {
            ServiceStatus(name: LiveUsageDataSource.claudeDesktopCardName, iconName: "claude",
                          sessionResetAt: now, weeklyResetAt: now,
                          sessionRemainingPercent: 40, weeklyRemainingPercent: 60,
                          models: [], isAvailable: true, statusNote: nil,
                          account: AccountInfo(plan: "Team", org: org))
        }
        XCTAssertNil(LiveUsageDataSource.otherAccountCard(desktop(org: nil), cliOrg: "org-a"))
        XCTAssertNil(LiveUsageDataSource.otherAccountCard(desktop(org: "org-a"), cliOrg: "org-a"))
        XCTAssertNil(LiveUsageDataSource.otherAccountCard(desktop(org: "org-b"), cliOrg: nil))
        XCTAssertNil(LiveUsageDataSource.otherAccountCard(nil, cliOrg: "org-a"))
        XCTAssertEqual(LiveUsageDataSource.otherAccountCard(desktop(org: "org-b"), cliOrg: "org-a")?.account?.org, "org-b")
    }

    /// Every picker option names its login: the e-mail when there is one, else the card's own name,
    /// so two Claude logins on one plan are never the same-looking choice.
    func testPickerSubtitleNamesTheLogin() {
        let metric = { (label: String) in WindowMetric(label: label, percent: 50, resetAt: nil) }
        let cli = ProviderPayload(name: "Claude", iconName: "claude", isAvailable: true, fiveHour: [metric("Claude")],
                                  title: "Claude", plan: "Team", email: "a@b.c")
        let desktop = ProviderPayload(name: "Claude Desktop", iconName: "claude", isAvailable: true,
                                      fiveHour: [metric("Claude Desktop")], title: "Claude", plan: "Team")
        let ag = ProviderPayload(name: "Antigravity", iconName: "antigravity", isAvailable: true,
                                 fiveHour: [metric("Claude")], title: "Antigravity", plan: "Pro", email: "x@y.z")
        let bare = ProviderPayload(name: "Codex", iconName: "codex", isAvailable: true, fiveHour: [metric("Codex")])
        XCTAssertEqual(cli.optionSubtitle(cli.fiveHour[0]), "Team · a@b.c")
        XCTAssertEqual(desktop.optionSubtitle(desktop.fiveHour[0]), "Team · Claude Desktop")
        XCTAssertEqual(ag.optionSubtitle(ag.fiveHour[0]), "Antigravity · Pro · x@y.z")
        XCTAssertNil(bare.optionSubtitle(bare.fiveHour[0]))
    }

    /// A real Claude.app card on another account reaches the picker under its own name.
    func testDesktopCardPayloadKeepsItsName() {
        let desktop = ServiceStatus(name: LiveUsageDataSource.claudeDesktopCardName, iconName: "claude",
                                    sessionResetAt: now, weeklyResetAt: now,
                                    sessionRemainingPercent: 40, weeklyRemainingPercent: 60,
                                    models: [], isAvailable: true, statusNote: nil,
                                    account: AccountInfo(plan: "Team", org: "org-b"))
        let p = WidgetBridge.makePayload([desktop], generatedAt: now).providers[0]
        XCTAssertEqual(p.title, "Claude")
        XCTAssertNil(p.email)
        XCTAssertEqual(p.optionSubtitle(p.fiveHour[0]), "Team · Claude Desktop")
    }

    /// A model's own cap (Fable) rides the account face as a chip naming its window, as in the popover.
    func testModelCapRidesTheAccountFaceAsAChip() {
        let reset = now.addingTimeInterval(3 * 86_400)
        let claude = ServiceStatus(
            name: "Claude", iconName: "claude",
            sessionResetAt: nil, weeklyResetAt: nil, sessionRemainingPercent: 90, weeklyRemainingPercent: 80,
            models: [ModelStatus(name: "Fable", remainingPercent: 60, resetAt: reset),
                     ModelStatus(name: "Credits", remainingPercent: 0, resetAt: nil, valueText: "$5")],
            isAvailable: true, statusNote: nil)
        let chips = WidgetBridge.makePayload([claude], generatedAt: now).providers[0].fiveHour[0].chips
        XCTAssertEqual(chips.map(\.name), ["Fable · 7\(TimeFormatter.dayUnit)"])
        XCTAssertEqual(chips.map(\.percent), [60])
        XCTAssertEqual(chips.first?.resetAt, reset)
    }

    /// Antigravity's Claude rides Gemini's face as two chips; its own face (still pickable) carries none.
    func testAntigravityClaudeRidesGeminiAsChips() {
        let ag = ServiceStatus(
            name: "Antigravity", iconName: "antigravity",
            sessionResetAt: nil, weeklyResetAt: nil, sessionRemainingPercent: nil, weeklyRemainingPercent: nil,
            models: [ModelStatus(name: "Gemini", remainingPercent: 28, resetAt: now, window: .session),
                     ModelStatus(name: "Gemini", remainingPercent: 44, resetAt: now, window: .weekly),
                     ModelStatus(name: "Claude", remainingPercent: 6, resetAt: now, window: .session),
                     ModelStatus(name: "Claude", remainingPercent: 9, resetAt: now, window: .weekly)],
            isAvailable: true, statusNote: nil)
        let faces = WidgetBridge.makePayload([ag], generatedAt: now).providers[0].fiveHour
        XCTAssertEqual(faces.map(\.label), ["Gemini", "Claude"])
        XCTAssertEqual(faces[0].chips.map(\.name), ["Claude · 5\(TimeFormatter.hourUnit)",
                                                    "Claude · 7\(TimeFormatter.dayUnit)"])
        XCTAssertEqual(faces[0].chips.map(\.percent), [6, 9])
        XCTAssertEqual(faces[1].chips, [])
    }
}
