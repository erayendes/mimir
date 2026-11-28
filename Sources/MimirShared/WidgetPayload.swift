import Foundation
import SwiftUI

// The app→widget contract. The menu-bar app maps its live `[ServiceStatus]` into this compact,
// Codable snapshot (see `WidgetBridge`) and writes it to the App Group container; the widget
// extension (sandboxed, no keychain/network) only ever decodes this file. `resetAt` stays a
// `Date` — never a pre-rendered string — so each timeline entry recomputes the countdown and
// reset clock live as time passes between WidgetKit's throttled reloads.

public struct WidgetPayload: Codable {
    public var generatedAt: Date
    public var providers: [ProviderPayload]

    public init(generatedAt: Date, providers: [ProviderPayload]) {
        self.generatedAt = generatedAt
        self.providers = providers
    }
}

public struct ProviderPayload: Codable, Equatable {
    public var name: String          // "Claude" / "Codex" / "Antigravity"
    public var iconName: String      // brand asset stem: "claude" / "codex" / "antigravity"
    public var isAvailable: Bool
    public var fiveHour: [WindowMetric]   // the prominent 5h windows (1 for Claude/Codex, 2 for AG)
    // The live source has been unreachable too long to trust the last reading: the widget renders an
    // actionable "couldn't fetch" state (a message in place of the numbers) instead of stale ones. The
    // `fiveHour` labels are still carried so the rows know what to render.
    public var unavailable: Bool
    // Last-known reading shown while the live source is briefly unusable — e.g. Claude's access token
    // expired and Claude Code must renew it (Mimir won't rotate Claude Code's token).
    // The widget dims such rows and makes them tappable so a tap triggers that refresh in the host.
    public var isStale: Bool
    // The provider's own name ("Claude" for the second login stored as "Claude Work"), and the login
    // behind the card: its plan and e-mail. `name` stays the identity the widget's picker stores.
    public var title: String?
    public var plan: String?
    public var email: String?
    /// The login is gone: the face shows these words (what to run) in place of the numbers.
    public var loginNote: String?

    public init(name: String, iconName: String, isAvailable: Bool, fiveHour: [WindowMetric],
                unavailable: Bool = false, isStale: Bool = false,
                title: String? = nil, plan: String? = nil, email: String? = nil, loginNote: String? = nil) {
        self.name = name
        self.iconName = iconName
        self.isAvailable = isAvailable
        self.fiveHour = fiveHour
        self.unavailable = unavailable
        self.isStale = isStale
        self.title = title
        self.plan = plan
        self.email = email
        self.loginNote = loginNote
    }

    /// What a window of this provider is called on screen: an account-level window carries the
    /// provider's identity as its label, so it shows the provider's own name; a family ("Gemini")
    /// keeps its own.
    public func displayLabel(_ metric: WindowMetric) -> String {
        metric.label == name ? (title ?? name) : metric.label
    }

    /// The line under a window in the widget's model picker: the app a family belongs to, then the
    /// login — plan and e-mail. A card with no e-mail (Claude.app's own session) is named instead,
    /// so two logins of one provider on one plan never read as the same choice.
    public func optionSubtitle(_ metric: WindowMetric) -> String? {
        let display = title ?? name
        let login = email ?? (name == display ? nil : name)
        let parts = [metric.label == name ? nil : display, plan, login].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    /// The widget picker's id for one window: provider and label, since a label alone isn't unique —
    /// Antigravity's "Claude" family and Claude Code's own card are both "Claude".
    public static func optionID(provider: String, label: String) -> String { "\(provider)|\(label)" }

    /// Whether a saved picker id names this window. Ids saved before 3.1 carry the label only: they
    /// match by label, and Antigravity's former "Claude/GPT" family finds its "Claude".
    public static func option(_ id: String, matches provider: String, label: String) -> Bool {
        if id.contains("|") { return id == optionID(provider: provider, label: label) }
        if id == "Claude/GPT" { return provider == "Antigravity" && label == "Claude" }
        return id == label
    }

    private enum CodingKeys: String, CodingKey {
        case name, iconName, isAvailable, fiveHour, unavailable, isStale, title, plan, email, loginNote
    }

    // Custom decode so a payload written by an older app version (no `unavailable`/`isStale` key) still
    // reads — otherwise the widget would fail to decode and blank out during the post-update window.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = try c.decode(String.self, forKey: .name)
        iconName = try c.decode(String.self, forKey: .iconName)
        isAvailable = try c.decode(Bool.self, forKey: .isAvailable)
        fiveHour = try c.decode([WindowMetric].self, forKey: .fiveHour)
        unavailable = try c.decodeIfPresent(Bool.self, forKey: .unavailable) ?? false
        isStale = try c.decodeIfPresent(Bool.self, forKey: .isStale) ?? false
        title = try c.decodeIfPresent(String.self, forKey: .title)
        plan = try c.decodeIfPresent(String.self, forKey: .plan)
        email = try c.decodeIfPresent(String.self, forKey: .email)
        loginNote = try c.decodeIfPresent(String.self, forKey: .loginNote)
    }
}

/// Whole days in a non-session quota window, for labelling it by its REAL length instead of
/// assuming "longer than a session means exactly 7 days". OpenAI's ChatGPT Go plan moved to a
/// ~30-day window in mid-2026, which a hardcoded "7d" badge would misreport.
///
/// Derived from the window's total length, never from how far the reset is — on day 27 of a
/// 30-day window the remaining time is 3 days, but the window is still a 30-day one.
/// Returns nil for session-length (<= 6h) or unknown windows, so callers can omit the badge
/// rather than print a wrong number.
public func quotaWindowDays(_ windowSeconds: TimeInterval?) -> Int? {
    guard let windowSeconds, windowSeconds > 6 * 3600 else { return nil }
    return max(1, Int((windowSeconds / 86_400).rounded()))
}

/// A spent window's face, shared by the popover panel and the widget: no gauge, just how long until
/// it refills and when.
public enum SpentFace {
    /// "04:12" under a day; past a day the whole days go in front ("3g 23:12"), since a week or a
    /// 30-day window in bare hours is unreadable. Rounded up: "00:00" would say it's already back.
    public static func countdown(_ interval: TimeInterval, dayUnit: String) -> String {
        let minutes = max(0, Int((interval / 60).rounded(.up)))
        let clock = String(format: "%02d:%02d", minutes / 60 % 24, minutes % 60)
        return minutes >= 1440 ? "\(minutes / 1440)\(dayUnit) \(clock)" : clock
    }

    /// The day and hour it refills, as the card's reset row writes it: "Cumartesi 21:00".
    public static func moment(_ at: Date) -> String { formatter.string(from: at) }

    private static let formatter: DateFormatter = {
        let f = DateFormatter(); f.setLocalizedDateFormatFromTemplate("EEEE HH:mm"); return f
    }()

    /// Whether the spent window `reset` answers for is the long one (it wins over the session).
    public static func longIsSpent(_ long: (percent: Int, resetAt: Date?)?, now: Date) -> Bool {
        guard let long, long.percent <= 0, let at = long.resetAt else { return false }
        return at > now
    }

    /// The line over the countdown that names the spent window: five-hour, weekly, or an N-day one.
    public static func title(long: Bool, days: Int?) -> String {
        guard long else { return String(localized: "spent.session") }
        guard let days, days != 7 else { return String(localized: "spent.weekly") }
        return String(format: String(localized: "spent.days"), days)
    }

    /// The reset of the window that's spent, the long one first (it gates the session beside it),
    /// then the session. nil when nothing is spent, or a spent window's reset is unknown or past.
    public static func reset(session: (percent: Int, resetAt: Date?)?,
                             long: (percent: Int, resetAt: Date?)?, now: Date) -> Date? {
        for window in [long, session] {
            if let window, window.percent <= 0, let at = window.resetAt, at > now { return at }
        }
        return nil
    }
}

public enum QuotaTone: String, Codable { case green, amber, red }

/// A model's own cap shown as a chip under the face ("Fable · 7g", Antigravity's "Claude · 5s").
public struct ModelChip: Codable, Equatable {
    public var name: String
    public var percent: Int
    public var resetAt: Date?
    public var tone: QuotaTone?

    public init(name: String, percent: Int, resetAt: Date?, tone: QuotaTone? = nil) {
        self.name = name
        self.percent = percent
        self.resetAt = resetAt
        self.tone = tone
    }
}

public struct WindowMetric: Codable, Equatable {
    public var label: String         // row label: "Claude" / "Gemini" / "Sonnet" …
    public var percent: Int          // remaining %, drives bar width + status colour
    public var resetAt: Date?        // when the window refills — countdown + HH:mm computed per entry
    // The weekly (7-day) quota that gates this same model/account, when known. Lets the widget show
    // the 7g line and grey a model out when its week is spent — a fresh 5h window isn't usable then.
    public var weeklyPercent: Int?
    public var weeklyResetAt: Date?
    // True when `percent`/`resetAt` describe the weekly (7g) window rather than the 5-hour (5s) one —
    // i.e. this service has no active 5h window (Codex Go, or Codex while OpenAI had it removed in July 2026), so the widget
    // shows its weekly reading as the headline and labels the pill "7g" instead of "5s".
    public var isWeekly: Bool
    // Real length of the window `percent`/`resetAt` describe, when the provider reports one. Lets the
    // widget label it by its actual size (7d vs 30d) instead of assuming weekly. nil = unknown.
    public var windowSeconds: TimeInterval?
    /// App-computed pace for the long window (weekly, or the headline when `isWeekly`).
    /// Nil during the early stretch, for stale readings, and in older payloads.
    public var tone: QuotaTone?
    public var idealPercent: Double?
    public var note: String?
    /// The service's model caps, on the metric whose face they sit under. Empty in older payloads.
    public var chips: [ModelChip]

    public init(label: String, percent: Int, resetAt: Date?,
                weeklyPercent: Int? = nil, weeklyResetAt: Date? = nil, isWeekly: Bool = false,
                windowSeconds: TimeInterval? = nil, tone: QuotaTone? = nil,
                idealPercent: Double? = nil, note: String? = nil, chips: [ModelChip] = []) {
        self.label = label
        self.percent = percent
        self.resetAt = resetAt
        self.weeklyPercent = weeklyPercent
        self.weeklyResetAt = weeklyResetAt
        self.isWeekly = isWeekly
        self.windowSeconds = windowSeconds
        self.tone = tone
        self.idealPercent = idealPercent
        self.note = note
        self.chips = chips
    }

    private enum CodingKeys: String, CodingKey {
        case label, percent, resetAt, weeklyPercent, weeklyResetAt, isWeekly, windowSeconds
        case tone, idealPercent, note, chips
    }

    // Custom decode so a payload written by an older app version (no `isWeekly`/`windowSeconds` key)
    // still reads — otherwise the widget would fail to decode and blank out post-update.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        label = try c.decode(String.self, forKey: .label)
        percent = try c.decode(Int.self, forKey: .percent)
        resetAt = try c.decodeIfPresent(Date.self, forKey: .resetAt)
        weeklyPercent = try c.decodeIfPresent(Int.self, forKey: .weeklyPercent)
        weeklyResetAt = try c.decodeIfPresent(Date.self, forKey: .weeklyResetAt)
        isWeekly = try c.decodeIfPresent(Bool.self, forKey: .isWeekly) ?? false
        windowSeconds = try c.decodeIfPresent(TimeInterval.self, forKey: .windowSeconds)
        tone = try c.decodeIfPresent(QuotaTone.self, forKey: .tone)
        idealPercent = try c.decodeIfPresent(Double.self, forKey: .idealPercent)
        note = try c.decodeIfPresent(String.self, forKey: .note)
        chips = try c.decodeIfPresent([ModelChip].self, forKey: .chips) ?? []
    }
}

/// Reads/writes the single `widget_payload.json` in the App Group container. Atomic write avoids a
/// half-written file racing a widget read; a missing/corrupt file decodes to `nil` (widget shows
/// its placeholder). Replaces the P0 `WidgetSpike`.
public enum WidgetStore {
    private static var url: URL? {
        MimirAppGroup.containerURL?.appendingPathComponent("widget_payload.json")
    }

    public static func write(_ payload: WidgetPayload) {
        guard let url, let data = try? JSONEncoder.widget.encode(payload) else { return }
        // The non-sandboxed app may be the first to touch the container; create it if absent.
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
                                                 withIntermediateDirectories: true)
        try? data.write(to: url, options: .atomic)
    }

    public static func read() -> WidgetPayload? {
        guard let url, let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder.widget.decode(WidgetPayload.self, from: data)
    }
}

extension JSONEncoder {
    static var widget: JSONEncoder {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        return e
    }
}

extension JSONDecoder {
    static var widget: JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }
}
