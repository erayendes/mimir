import XCTest
@testable import Mimir

/// Telemetry is privacy-first: the pure `shouldSend` gate decides whether anything is ever
/// transmitted (dev builds and opted-out users never send), and the parameter producers must
/// emit categorical values only — never a quota percentage, credit, or any other raw value.
final class TelemetryTests: XCTestCase {
    func testShouldSendOnlyWhenEnabledAndNotDev() {
        XCTAssertTrue(Telemetry.shouldSend(isDev: false, enabled: true))
        XCTAssertFalse(Telemetry.shouldSend(isDev: true, enabled: true))    // dev never sends
        XCTAssertFalse(Telemetry.shouldSend(isDev: false, enabled: false))  // opt-out
        XCTAssertFalse(Telemetry.shouldSend(isDev: true, enabled: false))
    }

    func testActiveProviderNamesCoverInUseProvidersOnly() {
        let svcs = [
            ServiceStatus(name: "Claude", iconName: "claude", sessionResetAt: nil, weeklyResetAt: nil,
                          sessionRemainingPercent: 9, weeklyRemainingPercent: 11, models: [],
                          isAvailable: true, statusNote: nil),
            ServiceStatus(name: "Codex", iconName: "codex", sessionResetAt: nil, weeklyResetAt: nil,
                          models: [], isAvailable: false, statusNote: nil, isStale: true),
            ServiceStatus(name: "Codex Private Folder", iconName: "codex", sessionResetAt: nil,
                          weeklyResetAt: nil, models: [], isAvailable: true, statusNote: nil),
            ServiceStatus(name: "Unknown", iconName: "private", sessionResetAt: nil,
                          weeklyResetAt: nil, models: [], isAvailable: true, statusNote: nil),
            ServiceStatus(name: "Antigravity", iconName: "antigravity", sessionResetAt: nil,
                          weeklyResetAt: nil, models: [], isAvailable: false, statusNote: nil),
        ]
        let names = Telemetry.activeProviderNames(from: svcs)
        XCTAssertEqual(names, ["claude", "codex"])  // stale still counts as in-use
        XCTAssertFalse(names.contains("antigravity"))
        // No quota value may leak into the payload.
        XCTAssertFalse(names.contains("9"))
        XCTAssertFalse(names.contains("11"))
    }

    func testWidgetParametersCountFamilies() {
        // Small and Medium are the supported families; every other one is ignored.
        let p = Telemetry.widgetParameters(families: ["systemSmall", "systemSmall", "systemMedium", "systemLarge"])
        XCTAssertEqual(p, ["widget_small": "2", "widget_medium": "1"])
        XCTAssertEqual(Telemetry.widgetParameters(families: []), ["widget_small": "0", "widget_medium": "0"])
    }

    func testFirstDetectionsPersistAcrossRefreshesAndRelaunch() throws {
        let suite = "TelemetryTests." + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        XCTAssertEqual(Telemetry.firstDetections(["codex", "codex", "Private Label"], defaults: defaults), ["codex"])
        XCTAssertEqual(Telemetry.firstDetections([], defaults: defaults), [])
        let nextLaunch = try XCTUnwrap(UserDefaults(suiteName: suite))
        XCTAssertEqual(Telemetry.firstDetections(["claude", "codex"], defaults: nextLaunch), ["claude"])
        XCTAssertEqual(Telemetry.firstDetections(["claude", "codex"], defaults: nextLaunch), [])
    }

    func testPercentBucketsHaveFixedBoundaries() {
        let cases: [(Int?, String)] = [(nil, "unknown"), (-1, "unknown"), (0, "empty"), (1, "1_5"),
                                       (5, "1_5"), (6, "6_10"), (10, "6_10"), (11, "11_15"),
                                       (15, "11_15"), (16, "16_50"), (50, "16_50"), (51, "51_100"),
                                       (100, "51_100"), (101, "unknown")]
        for (percent, bucket) in cases { XCTAssertEqual(Telemetry.percentBucket(percent), bucket) }
    }

    func testReleaseChannelUsesBundleAndSparklePreference() {
        XCTAssertEqual(Telemetry.releaseChannel(version: "3.4", betaEnabled: false, local: false), "stable")
        XCTAssertEqual(Telemetry.releaseChannel(version: "3.4", betaEnabled: true, local: false), "beta")
        for version in ["3.4-beta", "3.4-beta.1"] {
            XCTAssertEqual(Telemetry.releaseChannel(version: version, betaEnabled: false, local: false), "beta")
            XCTAssertEqual(Telemetry.releaseChannel(version: version, betaEnabled: true, local: true), "internal")
        }
    }

    /// A lasting failure is reported once, not on every poll; a new reason or a recovery in between
    /// lets the next failure through. Cooldown snapshot reads (skipped) change nothing.
    func testFetchFailureReportedOnlyWhenReasonChanges() {
        func card(_ name: String, _ icon: String, _ reason: QuotaFetchFailure?) -> ServiceStatus {
            ServiceStatus(name: name, iconName: icon, sessionResetAt: nil, weeklyResetAt: nil, models: [],
                          isAvailable: reason == nil, statusNote: nil).withFetchFailure(reason)
        }
        var sent: [String: QuotaFetchFailure] = [:]
        let failing = [card("Claude", "claude", nil), card("Claude Work", "claude", .loginRequired),
                       card("Codex", "codex", .timeout), card("Private", "private", .network)]
        XCTAssertEqual(Telemetry.fetchFailuresToReport(failing, skipped: [], lastSent: &sent),
                       ["claude": .loginRequired, "codex": .timeout])
        XCTAssertEqual(Telemetry.fetchFailuresToReport(failing, skipped: [], lastSent: &sent), [:])
        let changed = [card("Claude", "claude", .rateLimited), card("Codex", "codex", .timeout)]
        XCTAssertEqual(Telemetry.fetchFailuresToReport(changed, skipped: [], lastSent: &sent),
                       ["claude": .rateLimited])
        let cooldown = [card("Claude", "claude", nil), card("Codex", "codex", nil)]
        XCTAssertEqual(Telemetry.fetchFailuresToReport(cooldown, skipped: ["Claude"], lastSent: &sent), [:])
        XCTAssertEqual(sent, ["claude": .rateLimited])
        XCTAssertEqual(Telemetry.fetchFailuresToReport(changed, skipped: [], lastSent: &sent), ["codex": .timeout])
    }

    /// Claude never installed: no event. Claude known but unreadable: one event, and the same reason on a
    /// user-initiated and a background refresh, so opening the popover does not reset the throttle.
    func testClaudeFailureReportedOnlyWhenKnownAndNotRepeatedAfterPopoverOpen() {
        func card(_ reason: QuotaFetchFailure?) -> ServiceStatus {
            ServiceStatus(name: "Claude", iconName: "claude", sessionResetAt: nil, weeklyResetAt: nil, models: [],
                          isAvailable: false, statusNote: nil).withFetchFailure(reason)
        }
        let none = LiveUsageDataSource.claudeFailureReason(nil, known: false, loginRequired: false)
        XCTAssertNil(none)
        var sent: [String: QuotaFetchFailure] = [:]
        XCTAssertEqual(Telemetry.fetchFailuresToReport([card(none)], skipped: [], lastSent: &sent), [:])

        let known = LiveUsageDataSource.claudeFailureReason(nil, known: true, loginRequired: false)
        XCTAssertEqual(known, .unavailable)
        XCTAssertEqual(Telemetry.fetchFailuresToReport([card(known)], skipped: [], lastSent: &sent),
                       ["claude": .unavailable])
        // The popover open is a user-initiated refresh: the same inputs, the same reason, no repeat.
        XCTAssertEqual(Telemetry.fetchFailuresToReport([card(known)], skipped: [], lastSent: &sent), [:])
        XCTAssertEqual(Telemetry.fetchFailuresToReport([card(known)], skipped: [], lastSent: &sent), [:])

        XCTAssertEqual(LiveUsageDataSource.claudeFailureReason(nil, known: false, loginRequired: true), .loginRequired)
        XCTAssertEqual(LiveUsageDataSource.claudeFailureReason(.network, known: false, loginRequired: false), .network)
    }

    func testFailureReasonSurvivesCardDecoration() {
        let card = ServiceStatus(name: "Private", iconName: "claude", sessionResetAt: nil, weeklyResetAt: nil,
                                 models: [], isAvailable: false, statusNote: nil)
        XCTAssertNil(card.fetchFailure)
        let result = card.withFetchFailure(.timeout).withAccount(nil).withInfoText("local").withCooldownHint(300)
        XCTAssertEqual(result.fetchFailure, .timeout)
    }
}
