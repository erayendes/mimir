import XCTest
@testable import Mimir

/// The pace of a long window: whether this rate lasts to the reset, and by how much it falls short.
final class QuotaPaceTests: XCTestCase {
    let week: TimeInterval = 7 * 86_400
    let now = Date(timeIntervalSince1970: 2_000_000_000)

    /// Halfway through a week with `used` spent, no history: the average pace alone.
    private func halfway(_ used: Int, window: TimeInterval? = nil, history: [QuotaReading] = []) -> QuotaPace {
        let window = window ?? week
        return QuotaPace.compute(remaining: 100 - used, resetAt: now.addingTimeInterval(window / 2),
                                 window: window, now: now, history: history)!
    }

    func testEmptyTimeDecidesTheTone() {
        // Halfway, empty time = half × (2u − 100) / u: 51 → 3.3h (under 2% of a week), 52 → 6.5h.
        XCTAssertEqual(halfway(51).tone, .green)
        XCTAssertNotNil(halfway(51).lastsFor)
        XCTAssertNil(halfway(51).note)
        XCTAssertEqual(halfway(52).tone, .amber)
        XCTAssertEqual(halfway(55).tone, .amber)   // 15.3h, under 10% (16.8h)
        XCTAssertEqual(halfway(56).tone, .red)     // 18h
        // Only red says it in words; amber is the colour alone.
        XCTAssertNil(halfway(55).note)
        XCTAssertNotNil(halfway(56).note)
        XCTAssertEqual(halfway(60).emptyFor!, 3.5 * 86_400 / 3, accuracy: 1)
    }

    func testThirtyDayWindowScales() {
        let month: TimeInterval = 30 * 86_400
        XCTAssertEqual(halfway(51, window: month).tone, .green)   // 14h, under 2% (14.4h)
        XCTAssertEqual(halfway(52, window: month).tone, .amber)   // 27.7h
        XCTAssertEqual(halfway(60, window: month).tone, .red)     // 5d
        // The early stretch is 5% of the window: a day and a half of thirty.
        let early = QuotaPace.compute(remaining: 100, resetAt: now.addingTimeInterval(month - 86_400),
                                      window: month, now: now)!
        XCTAssertEqual(early.tone, .early)
        XCTAssertNil(early.note)
    }

    /// Inside the first day what's spent counts as the whole day's use, so the forecast starts with
    /// the first percent and a quiet morning doesn't read as a week's burn.
    func testEarlyInTheWindowCountsAsADay() {
        func pace(remaining: Int, elapsed hours: Double = 7) -> QuotaPace {
            QuotaPace.compute(remaining: remaining, resetAt: now.addingTimeInterval(week - hours * 3600),
                              window: week, now: now)!
        }
        let untouched = pace(remaining: 100)
        XCTAssertEqual(untouched.tone, .early)
        XCTAssertTrue(untouched.unused)
        // No ideal line yet: it would only sit on the capsule's end.
        XCTAssertNil(untouched.idealPercent)
        XCTAssertEqual(untouched.info, String(localized: "pace.unused"))
        // 3% in 7h is 3% a day: about 20% more by the reset, 77% left over.
        let quiet = pace(remaining: 97)
        XCTAssertFalse(quiet.unused)
        XCTAssertEqual(quiet.tone, .green)
        XCTAssertEqual(quiet.leftAtReset, 77)
        // 30% in 4h is 30% a day: the rest lasts 2.3 days of 6.8.
        let busy = pace(remaining: 70, elapsed: 4)
        XCTAssertEqual(busy.tone, .red)
        XCTAssertEqual(busy.lastsFor!, 70.0 / 30 * 86_400, accuracy: 1)
    }

    func testForecastLines() {
        // Past the early stretch there's a forecast, and one line of it when it lasts.
        XCTAssertFalse(halfway(30).info!.contains("\n"))
        // Running out: how long it lasts, then how long it sits empty — 60 used halfway lasts 2.3 days of 3.5.
        let lines = halfway(60).info!.split(separator: "\n")
        XCTAssertEqual(lines.count, 2)
        XCTAssertEqual(halfway(60).lastsFor!, 3.5 * 86_400 * 2 / 3, accuracy: 1)
    }

    /// The early stretch is the longer of a day and 5% of the window.
    func testEarlyStretchIsADayOrFivePercent() {
        // How long the rest lasts when half is spent `hours` in: spread over the stretch until it's past.
        func lasts(elapsed hours: Double, window: TimeInterval) -> TimeInterval {
            QuotaPace.compute(remaining: 50, resetAt: now.addingTimeInterval(window - hours * 3600),
                              window: window, now: now)!.lastsFor!
        }
        let month: TimeInterval = 30 * 86_400
        XCTAssertEqual(QuotaPace.earlyStretch(week), 86_400)
        XCTAssertEqual(QuotaPace.earlyStretch(month), 36 * 3600)
        XCTAssertEqual(lasts(elapsed: 12, window: week), 24 * 3600, accuracy: 1)
        XCTAssertEqual(lasts(elapsed: 25, window: week), 25 * 3600, accuracy: 1)
        XCTAssertEqual(lasts(elapsed: 12, window: month), 36 * 3600, accuracy: 1)
        XCTAssertEqual(lasts(elapsed: 40, window: month), 40 * 3600, accuracy: 1)
    }

    func testLeftOverAtReset() {
        // 30 used in 3.5 days: 70 left, 30 more at this rate, 40 to spare.
        let pace = halfway(30)
        XCTAssertEqual(pace.tone, .green)
        XCTAssertEqual(pace.leftAtReset, 40)
        // What's left over is the bubble's, not the capsule's.
        XCTAssertNil(pace.note)
        XCTAssertEqual(pace.idealPercent ?? -1, 50, accuracy: 0.01)
        XCTAssertEqual(halfway(45).leftAtReset, 10)
    }

    func testNothingSpentGivesNoForecast() {
        let pace = halfway(0)
        XCTAssertEqual(pace.tone, .green)
        XCTAssertTrue(pace.unused)
        XCTAssertNil(pace.leftAtReset)
        XCTAssertNil(pace.lastsFor)
        XCTAssertEqual(pace.info, String(localized: "pace.unused"))
        // The first percent spent brings the forecast back.
        XCTAssertFalse(halfway(1).unused)
        XCTAssertNotNil(halfway(1).leftAtReset)
    }

    func testTheLastDaysPaceWinsWhenFaster() {
        // The same 30 used, but all of it today: 30 a day runs 70 out in 2.3 days, 1.2 days early.
        let today = [QuotaReading(at: now.addingTimeInterval(-86_400), percent: 100,
                                  resetAt: now.addingTimeInterval(3.5 * 86_400))]
        let pace = halfway(30, history: today)
        XCTAssertEqual(pace.tone, .red)
        XCTAssertEqual(pace.emptyFor!, 3.5 * 86_400 - 70.0 / 30 * 86_400, accuracy: 1)
    }

    func testTheLastDaysPaceNeedsThreeHoursAndOnlyADay() {
        let reset = now.addingTimeInterval(3.5 * 86_400)
        let tooShort = [QuotaReading(at: now.addingTimeInterval(-2 * 3600), percent: 100, resetAt: reset)]
        XCTAssertEqual(halfway(30, history: tooShort).leftAtReset, 40)
        let tooOld = [QuotaReading(at: now.addingTimeInterval(-31 * 3600), percent: 100, resetAt: reset)]
        XCTAssertEqual(halfway(30, history: tooOld).leftAtReset, 40)
        // A slower few hours don't soften the average…
        let slowHours = [QuotaReading(at: now.addingTimeInterval(-10 * 3600), percent: 71, resetAt: reset)]
        XCTAssertEqual(halfway(30, history: slowHours).leftAtReset, 40)
    }

    /// With a full day of readings the pace is that day's, slower or faster than the week so far.
    func testAFullDaySetsThePaceEitherWay() {
        let reset = now.addingTimeInterval(3.5 * 86_400)
        // 30 used, but only 2 of it in the last day: 2 a day leaves 63 of 70 at the reset.
        let slow = [QuotaReading(at: now.addingTimeInterval(-86_400), percent: 72, resetAt: reset)]
        XCTAssertEqual(halfway(30, history: slow).leftAtReset, 63)
        // Nothing spent today: the pace falls back to the week's average, not to zero.
        let idle = [QuotaReading(at: now.addingTimeInterval(-21 * 3600), percent: 70, resetAt: reset)]
        XCTAssertEqual(halfway(30, history: idle).leftAtReset, 41)
        // A night with the Mac off: the reading just past a day back still anchors it, not this morning's.
        let night = [QuotaReading(at: now.addingTimeInterval(-24.5 * 3600), percent: 72, resetAt: reset),
                     QuotaReading(at: now.addingTimeInterval(-15 * 3600), percent: 72, resetAt: reset)]
        XCTAssertEqual(halfway(30, history: night).leftAtReset, 63)
        // A day short of 20 hours is not a full day yet.
        let partial = [QuotaReading(at: now.addingTimeInterval(-19 * 3600), percent: 70, resetAt: reset)]
        XCTAssertEqual(halfway(30, history: partial).leftAtReset, 40)
    }

    /// A week window `elapsed` hours in, with readings given as (hours ago, percent), oldest first.
    private func week(_ remaining: Int, elapsed: Double, _ readings: [(Double, Int)]) -> QuotaPace {
        let reset = now.addingTimeInterval(week - elapsed * 3600)
        let history = readings.map { QuotaReading(at: now.addingTimeInterval(-$0.0 * 3600), percent: $0.1, resetAt: reset) }
        return QuotaPace.compute(remaining: remaining, resetAt: reset, window: week, now: now, history: history)!
    }

    /// 88 → 68 in a burst yesterday, nothing since: the burst fades and what's left lasts.
    func testABurstThenIdleFadesBackToTheAverage() {
        let pace = week(68, elapsed: 73, [(18, 88), (17.8, 71), (17.5, 68), (1, 68), (0.2, 68)])
        XCTAssertEqual(pace.tone, .green)
        XCTAssertEqual(pace.leftAtReset, 23)
    }

    func testABurstJustNowIsRed() {
        let pace = week(68, elapsed: 56, (2...24).reversed().map { (Double($0), 88) } + [(1, 71), (0.8, 68)])
        XCTAssertEqual(pace.tone, .red)
        XCTAssertEqual(pace.emptyFor!, 27.07 * 3600, accuracy: 60)
    }

    /// 2 an hour all day, then three hours off: still red.
    func testHeavyUseStaysRedThroughALunchBreak() {
        let day: [(Double, Int)] = (3...24).reversed().map { (Double($0), 34 + 2 * $0) }
        let pace = week(40, elapsed: 108, day + [(2, 40), (1, 40)])
        XCTAssertEqual(pace.tone, .red)
        XCTAssertEqual(pace.emptyFor!, 28.75 * 3600, accuracy: 60)
    }

    /// The Mac was off through the burst: no reading at this level yet, so nothing has faded.
    func testABurstWhileTheMacWasOffIsRed() {
        let pace = week(68, elapsed: 73, [(20, 88)])
        XCTAssertEqual(pace.tone, .red)
        XCTAssertEqual(pace.emptyFor!, 27 * 3600, accuracy: 60)
    }

    func testSpanRoundsToHoursThenDays() {
        XCTAssertEqual(QuotaPace.span(20 * 60).count, 1)
        XCTAssertEqual(QuotaPace.span(8.4 * 3600).count, 8)
        XCTAssertFalse(QuotaPace.span(23 * 3600).days)
        XCTAssertEqual(QuotaPace.span(2.4 * 86_400).count, 2)
        XCTAssertTrue(QuotaPace.span(30 * 3600).days)
    }

    func testHistoryKeepsOneWindowForADay() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("pace-\(UUID()).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let reset = now.addingTimeInterval(3 * 86_400)
        let history = QuotaHistory(url: url)
        history.record([("Codex|weekly", 80, reset)], now: now)
        history.record([("Codex|weekly", 79, reset)], now: now.addingTimeInterval(300))   // within 10 min
        history.record([("Codex|weekly", 75, reset.addingTimeInterval(60))], now: now.addingTimeInterval(900))
        XCTAssertEqual(history.readings("Codex|weekly", resetAt: reset).map(\.percent), [80, 75])
        // It survives a relaunch.
        XCTAssertEqual(QuotaHistory(url: url).readings("Codex|weekly", resetAt: reset).count, 2)
        // A new window drops the old one's readings; a day on, so does age.
        history.record([("Codex|weekly", 100, reset.addingTimeInterval(week))], now: now.addingTimeInterval(1800))
        XCTAssertEqual(history.readings("Codex|weekly", resetAt: reset), [])
        history.record([("Other|weekly", 50, reset)], now: now.addingTimeInterval(2 * 86_400))
        XCTAssertEqual(history.readings("Codex|weekly", resetAt: reset.addingTimeInterval(week)), [])
    }

    /// Only long windows are kept: no five-hour session, no renewal credit, no extra quota.
    func testHistoryRecordsOnlyLongWindows() {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("pace-\(UUID()).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let reset = now.addingTimeInterval(86_400)
        let status = ServiceStatus(
            name: "Claude", iconName: "claude", sessionResetAt: reset, weeklyResetAt: reset,
            sessionRemainingPercent: 30, weeklyRemainingPercent: 60,
            models: [ModelStatus(name: "Fable", remainingPercent: 70, resetAt: reset),
                     ModelStatus(name: "Gemini", remainingPercent: 20, resetAt: reset, window: .session),
                     ModelStatus(name: "Luna", remainingPercent: 50, resetAt: reset, window: .weekly,
                                 groupLabel: LiveUsageDataSource.codexExtraLimitGroup)],
            isAvailable: true, statusNote: nil)
        let history = QuotaHistory(url: url)
        history.record(status, now: now)
        XCTAssertEqual(history.readings("Claude|weekly", resetAt: reset).map(\.percent), [60])
        XCTAssertEqual(history.readings("Claude|Fable", resetAt: reset).map(\.percent), [70])
        XCTAssertEqual(history.readings("Claude|Gemini", resetAt: reset), [])
        XCTAssertEqual(history.readings("Claude|Luna", resetAt: reset), [])
    }
}
