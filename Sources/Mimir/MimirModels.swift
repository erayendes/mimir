import Foundation

enum QuotaFetchFailure: String {
    case timeout, unavailable, network
    case loginRequired = "login_required"
    case rateLimited = "rate_limited"
    case invalidResponse = "invalid_response"
}

struct ServiceStatus: Identifiable {
    // Only an actual refresh outcome carries a failure. Snapshot reads during startup and cooldown do not.
    private(set) var fetchFailure: QuotaFetchFailure?
    func withFetchFailure(_ reason: QuotaFetchFailure?) -> Self {
        var result = self
        result.fetchFailure = reason
        return result
    }

    let id = UUID()
    let name: String
    let iconName: String
    let sessionResetAt: Date?
    let weeklyResetAt: Date?
    let sessionRemainingPercent: Int?
    let weeklyRemainingPercent: Int?
    /// Real length of the non-session window above, when the provider reports one (Codex does).
    /// The UI labels that window from this rather than assuming 7 days — OpenAI's Go plan uses a
    /// ~30-day window. nil = unknown, and the UI then falls back to its plain weekly label.
    let weeklyWindowSeconds: TimeInterval?
    let models: [ModelStatus]
    let isAvailable: Bool
    let statusNote: String?
    /// Last-known data shown because the live source is gone (e.g. Antigravity IDE closed).
    /// Not "available", but must survive the popover's unavailable-service filter so the
    /// user still sees the snapshot instead of the service silently vanishing.
    let isStale: Bool
    /// Optional explainer surfaced behind an (i) icon on the card — e.g. how the data is
    /// sourced and what the user must do to refresh it.
    let infoText: String?
    /// Transient signal (not displayed) telling `UsageStore` how to update this service's
    /// fetch cooldown: `nil` = leave cooldown unchanged, `0` = clear it (live success),
    /// `> 0` = back off for that many seconds (e.g. an HTTP 429 `Retry-After`).
    let cooldownHint: TimeInterval?
    /// True when the live source has been unreachable long enough (>15 min) that the last-known data
    /// is no longer trustworthy — the UI shows an actionable "couldn't fetch" state (small widget
    /// message / popover banner) instead of stale numbers. The model labels are kept so
    /// those surfaces still know which rows to render.
    let dataUnavailable: Bool
    /// Which login this card reads — its plan and e-mail, shown under the provider's name so two
    /// cards of one provider can be told apart. nil when the source doesn't say.
    let account: AccountInfo?
    /// The login itself is gone (token expired, and Mimir never refreshes it): the card's front says
    /// what to do — `statusNote` carries the words — instead of greying last-known numbers.
    let needsLogin: Bool

    init(
        name: String,
        iconName: String,
        sessionResetAt: Date?,
        weeklyResetAt: Date?,
        sessionRemainingPercent: Int? = nil,
        weeklyRemainingPercent: Int? = nil,
        weeklyWindowSeconds: TimeInterval? = nil,
        models: [ModelStatus],
        isAvailable: Bool,
        statusNote: String?,
        isStale: Bool = false,
        infoText: String? = nil,
        cooldownHint: TimeInterval? = nil,
        dataUnavailable: Bool = false,
        account: AccountInfo? = nil,
        needsLogin: Bool = false
    ) {
        self.name = name
        self.iconName = iconName
        self.sessionResetAt = sessionResetAt
        self.weeklyResetAt = weeklyResetAt
        self.sessionRemainingPercent = sessionRemainingPercent
        self.weeklyRemainingPercent = weeklyRemainingPercent
        self.weeklyWindowSeconds = weeklyWindowSeconds
        self.models = models
        self.isAvailable = isAvailable
        self.statusNote = statusNote
        self.isStale = isStale
        self.infoText = infoText
        self.cooldownHint = cooldownHint
        self.dataUnavailable = dataUnavailable
        self.account = account
        self.needsLogin = needsLogin
    }

    /// Return a copy with `infoText` attached. Lets the data layer set the explainer once
    /// at a single chokepoint rather than threading it through every construction site.
    func withInfoText(_ text: String?) -> ServiceStatus {
        copy(infoText: .some(text))
    }

    /// Return a copy with a different `statusNote` — used to stamp an actionable reason
    /// (e.g. "token expired — run /login in Claude Code") onto a loaded snapshot without rebuilding it.
    func withStatusNote(_ note: String?) -> ServiceStatus {
        copy(statusNote: .some(note))
    }

    /// Return a dimmed copy that says why it's old — a reading the live source couldn't confirm.
    func markedStale(_ note: String) -> ServiceStatus {
        copy(statusNote: .some(note), isStale: true)
    }

    /// A stale copy whose front asks for a new login, in `note`'s words.
    func markedNeedsLogin(_ note: String) -> ServiceStatus {
        copy(statusNote: .some(note), isStale: true, needsLogin: true)
    }

    /// Return a copy carrying a cooldown signal for `UsageStore` (see `cooldownHint`).
    func withCooldownHint(_ hint: TimeInterval?) -> ServiceStatus {
        copy(cooldownHint: .some(hint))
    }

    /// Return a copy carrying `account`, unless the source already named one — a provider that read
    /// the plan from its own response knows better than the local config file.
    func withAccount(_ account: AccountInfo?) -> ServiceStatus {
        copy(account: .some(self.account ?? account))
    }

    /// The provider's own name — "Claude" for the second login stored as "Claude Work". `name` stays
    /// the card's identity (snapshots, cooldowns, the widget's picker); this is what the user reads.
    var providerTitle: String {
        serviceDisplayOrder.first { name == $0 || name.hasPrefix("\($0) ") } ?? name
    }

    /// The provider and the login in one line — "Claude (eray@milowda.com)" — for the places that
    /// have no room for a second line: notifications, the banner.
    var titleWithAccount: String {
        account?.email.map { "\(providerTitle) (\($0))" } ?? providerTitle
    }

    /// One-field copy. Each parameter is a double optional: `nil` keeps the current value,
    /// `.some(x)` overwrites it (so passing `.some(nil)` can clear an optional field).
    private func copy(
        statusNote: String?? = nil,
        isStale: Bool? = nil,
        infoText: String?? = nil,
        cooldownHint: TimeInterval?? = nil,
        account: AccountInfo?? = nil,
        needsLogin: Bool? = nil
    ) -> ServiceStatus {
        ServiceStatus(
            name: name,
            iconName: iconName,
            sessionResetAt: sessionResetAt,
            weeklyResetAt: weeklyResetAt,
            sessionRemainingPercent: sessionRemainingPercent,
            weeklyRemainingPercent: weeklyRemainingPercent,
            weeklyWindowSeconds: weeklyWindowSeconds,
            models: models,
            isAvailable: isAvailable,
            statusNote: statusNote ?? self.statusNote,
            isStale: isStale ?? self.isStale,
            infoText: infoText ?? self.infoText,
            cooldownHint: cooldownHint ?? self.cooldownHint,
            dataUnavailable: dataUnavailable,
            account: account ?? self.account,
            needsLogin: needsLogin ?? self.needsLogin
        ).withFetchFailure(fetchFailure)
    }
}

/// The login behind a card: its plan ("Team", "Plus", "AI Pro") and e-mail for display, and `id` —
/// stable across token refreshes — so two sources that turn out to be one login become one card.
struct AccountInfo: Equatable {
    var plan: String?
    var email: String?
    var id: String?
    /// Claude's organization UUID — what Claude.app's session is matched on, since the app's
    /// organization list carries no account id.
    var org: String? = nil

    /// `claude_team` → "Team", `claude_max` → "Max". Unknown values keep their own word, so a new
    /// plan shows up as itself instead of vanishing. Max 20x ($200) is sold as "Ultra" now, but its
    /// organization type still says `claude_max`; only the rate-limit tier tells the two apart.
    static func claudePlan(_ organizationType: String?, rateLimitTier: String? = nil) -> String? {
        if organizationType == "claude_max", rateLimitTier?.hasSuffix("max_20x") == true { return "Ultra" }
        return planWord(organizationType.map { $0.hasPrefix("claude_") ? String($0.dropFirst(7)) : $0 })
    }

    /// Codex's `chatgpt_plan_type`: `plus` → "Plus", `team` → "Team". The Pro tiers take the names
    /// Codex's own `/status` gives them, since `prolite`/`promax` don't read as words.
    static func codexPlan(_ planType: String?) -> String? {
        switch planType {
        case "pro": "Pro 200"
        case "prolite": "Pro 100"
        case "promax": "Pro 500"
        default: planWord(planType)
        }
    }

    /// Antigravity's `userTier.name`: "Google AI Pro" → "Pro", the same short word Claude's and
    /// Codex's plans read as — a family name ("Gemini") has to fit beside it.
    static func antigravityPlan(_ tierName: String?) -> String? {
        guard let tierName, !tierName.isEmpty else { return nil }
        for prefix in ["Google AI ", "Google "] where tierName.hasPrefix(prefix) {
            return String(tierName.dropFirst(prefix.count))
        }
        return tierName
    }

    private static func planWord(_ raw: String?) -> String? {
        guard let raw, !raw.isEmpty else { return nil }
        return raw.split(separator: "_").map { $0.capitalized }.joined(separator: " ")
    }
}

/// Which quota window a model row belongs to. Lets the UI place a row in the weekly
/// summary vs the prominent session block without parsing (localized) labels.
enum ModelWindow {
    case weekly
    case session
}

/// The single top→bottom display order for the three services, read by BOTH the popover cards
/// (`PopoverView.contentView`) and the widget bridge. Keeping it in one place is
/// load-bearing: when the two defined the order independently they drifted, and a yellow dot lined
/// up with the wrong card. Change the order here and both move together.
let serviceDisplayOrder = ["Claude", "Codex", "Antigravity"]

extension Array where Element == ServiceStatus {
    /// Sorted into the canonical display order (Claude, Codex, Antigravity); unknown names last.
    /// Shared by the popover's cards and its notification banner so a service can't reorder between them.
    /// A second account ("Claude Work") sits right after its provider's main card.
    func sortedByDisplayOrder() -> [ServiceStatus] {
        func rank(_ name: String) -> Int {
            serviceDisplayOrder.firstIndex { name == $0 || name.hasPrefix("\($0) ") } ?? 99
        }
        return sorted { (rank($0.name), $0.name) < (rank($1.name), $1.name) }
    }
}

/// A second CLI login kept in its own config dir — `~/.claude-work` (`CLAUDE_CONFIG_DIR`) or
/// `~/.codex-work` (`CODEX_HOME`). Each one found becomes its own card, named after the dir's
/// suffix: `~/.codex-work` → "Codex Work". Nobody without such a dir sees any change.
struct ExtraAccount: Equatable {
    let name: String
    let dir: URL

    /// Dirs named `<base>-<suffix>` in the home folder that hold `marker` (the file that proves the
    /// CLI actually uses it), e.g. `~/.codex-work` holding `auth.json`.
    static func find(base: String, title: String, marker: String,
                     home: URL = FileManager.default.homeDirectoryForCurrentUser) -> [ExtraAccount] {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: home.path)) ?? []
        return names.filter { $0.hasPrefix("\(base)-") }.sorted().compactMap { entry in
            let suffix = String(entry.dropFirst(base.count + 1))
            let dir = home.appendingPathComponent(entry)
            guard !suffix.isEmpty,
                  FileManager.default.fileExists(atPath: dir.appendingPathComponent(marker).path) else { return nil }
            return ExtraAccount(name: "\(title) \(suffix.capitalized)", dir: dir)
        }
    }

    static var claude: [ExtraAccount] { find(base: ".claude", title: "Claude", marker: ".claude.json") }
    static var codex: [ExtraAccount] { find(base: ".codex", title: "Codex", marker: "auth.json") }
}

/// One 5-hour session window a service exposes, paired with the weekly (7g) quota that gates it.
/// Antigravity expands to one window per `.session` model (its weekly matched by name); Claude/Codex
/// carry a single account-level session. This is the one source of truth for "what gates a 5h window"
/// — shared by the menu-bar dots and the widget bridge so they can never drift apart.
struct SessionWindow: Equatable {
    let label: String
    let sessionPercent: Int?      // nil = no current reading
    let sessionResetAt: Date?
    let weeklyPercent: Int?
    let weeklyResetAt: Date?
    /// Real length of the weekly window, when known — carried to the widget so it can label a
    /// 30-day window as such instead of "7d". nil for per-model windows and unknown providers.
    var weeklyWindowSeconds: TimeInterval? = nil
}

/// A quota family's two windows (Antigravity's Gemini / Claude, Codex's Luna Reserve).
typealias QuotaFamily = (name: String, session: (percent: Int, resetAt: Date?)?, weekly: (percent: Int, resetAt: Date?)?)

/// A model's own cap that rides a chip under the panels. `paceKey` names the long window's pace
/// history; nil for a session, which has no pace.
struct ModelChipRow: Equatable {
    let name: String
    let percent: Int
    let resetAt: Date?
    let paceKey: String?
}

extension ServiceStatus {
    /// True when the provider reports account-level windows (Claude/Codex) rather than per-family
    /// ones (Antigravity).
    var hasServiceQuotas: Bool {
        sessionRemainingPercent != nil || weeklyRemainingPercent != nil
    }

    static func families(in models: [ModelStatus]) -> [QuotaFamily] {
        var order: [String] = []
        var bag: [String: (session: (percent: Int, resetAt: Date?)?, weekly: (percent: Int, resetAt: Date?)?)] = [:]
        for model in models where model.valueText == nil {
            if bag[model.name] == nil { order.append(model.name); bag[model.name] = (nil, nil) }
            if model.window == .weekly {
                bag[model.name]?.weekly = (model.remainingPercent, model.resetAt)
            } else {
                bag[model.name]?.session = (model.remainingPercent, model.resetAt)
            }
        }
        return order.map { (name: $0, session: bag[$0]?.session ?? nil, weekly: bag[$0]?.weekly ?? nil) }
    }

    /// The families that get a panel: those with a five-hour window. A weekly-only family is one
    /// model's own cap and goes to a chip — unless no family has a session, when all stay panels.
    var panelFamilies: [QuotaFamily] {
        let all = Self.families(in: models)
        let withSession = all.filter { $0.session != nil }
        return withSession.isEmpty ? all : withSession
    }

    /// Weekly caps on a single model (Claude's Fable) and weekly-only Antigravity families. They only bite
    /// when you pick that model, so each rides a chip under the panels instead of claiming one.
    /// Every chip names its window.
    var modelChips: [ModelChipRow] {
        let week = "7\(TimeFormatter.dayUnit)"
        if hasServiceQuotas {
            return models.filter { $0.valueText == nil && $0.groupLabel == nil }
                .map { ModelChipRow(name: "\($0.name) · \(week)", percent: $0.remainingPercent,
                                    resetAt: $0.resetAt, paceKey: $0.name) }
        }
        let panelNames = Set(panelFamilies.map(\.name))
        return Self.families(in: models).filter { !panelNames.contains($0.name) }.flatMap { family in
            [family.session.map { ModelChipRow(name: "\(family.name) · 5\(TimeFormatter.hourUnit)",
                                               percent: $0.percent, resetAt: $0.resetAt, paceKey: nil) },
             family.weekly.map { ModelChipRow(name: "\(family.name) · \(week)", percent: $0.percent,
                                              resetAt: $0.resetAt, paceKey: family.name) }]
                .compactMap { $0 }
        }
    }
}

extension ServiceStatus {
    var sessionWindows: [SessionWindow] {
        // A plan's extra quota (Codex's Luna Reserve) has a session row too, but it's not the
        // account's own: taken here, it replaced Codex's session in the widget and the menu bar.
        let sessionModels = models.filter { $0.window == .session && $0.groupLabel == nil }
        if !sessionModels.isEmpty {
            return sessionModels.map { m in
                let weekly = models.first { $0.window == .weekly && $0.name == m.name }
                return SessionWindow(label: m.name, sessionPercent: m.remainingPercent, sessionResetAt: m.resetAt,
                                     weeklyPercent: weekly?.remainingPercent, weeklyResetAt: weekly?.resetAt)
            }
        }
        // No per-model sessions → the account-level session (Claude/Codex). `sessionPercent` may be
        // nil (a service visible only on its weekly reading): kept as one window so the menu bar still
        // shows a placeholder dot, while the widget drops it (no 5h number to render).
        return [SessionWindow(label: name, sessionPercent: sessionRemainingPercent, sessionResetAt: sessionResetAt,
                              weeklyPercent: weeklyRemainingPercent, weeklyResetAt: weeklyResetAt,
                              weeklyWindowSeconds: weeklyWindowSeconds)]
    }
}

struct ModelStatus: Identifiable {
    let id = UUID()
    let name: String
    let remainingPercent: Int
    let resetAt: Date?
    let valueText: String?
    /// For a `valueText` row (e.g. a credit balance) whose level isn't a 0–100 percent: set true
    /// when it's below its threshold, so the menu-bar low-quota badge can trigger on it. Percentage
    /// rows leave this false and are judged by `remainingPercent` instead.
    let isLow: Bool
    /// Weekly vs session window (Antigravity's grouped rows). `nil` for credit rows.
    let window: ModelWindow?
    /// Sub-line under a `valueText` row (e.g. "first expires in 3d" under the reset credits count).
    let caption: String?
    /// SF Symbol drawn left of a `valueText` row's label. nil → no icon.
    let symbol: String?
    /// Heading this row belongs under ("Renewal credit", "Cloud session credits"). Rows sharing one
    /// are drawn as a group: the heading once, carrying the icon, then a line each. nil → the row
    /// stands on its own. Lets a provider name its own group instead of the view hardcoding one.
    let groupLabel: String?

    init(name: String, remainingPercent: Int, resetAt: Date?, valueText: String? = nil, isLow: Bool = false,
         window: ModelWindow? = nil, caption: String? = nil, symbol: String? = nil,
         groupLabel: String? = nil) {
        self.name = name
        self.remainingPercent = remainingPercent
        self.resetAt = resetAt
        self.valueText = valueText
        self.isLow = isLow
        self.window = window
        self.caption = caption
        self.symbol = symbol
        self.groupLabel = groupLabel
    }
}

enum TimeFormatter {
    /// Localised single-letter unit suffixes — en: d/h/m, tr: g/s/d.
    static var dayUnit: String { String(localized: "duration.unit.day") }
    static var hourUnit: String { String(localized: "duration.unit.hour") }
    static var minuteUnit: String { String(localized: "duration.unit.minute") }

    static func duration(from interval: TimeInterval) -> String {
        duration(from: interval, day: dayUnit, hour: hourUnit, minute: minuteUnit)
    }

    /// Unit-injectable core so the numeric breakdown can be unit-tested without a locale,
    /// and so the localised suffixes are applied in exactly one place.
    static func duration(from interval: TimeInterval, day: String, hour: String, minute: String) -> String {
        let clamped = max(0, Int(interval.rounded(.down)))
        let days = clamped / 86_400
        let hours = (clamped % 86_400) / 3_600
        let minutes = (clamped % 3_600) / 60

        if days > 0 {
            if hours > 0 { return "\(days)\(day) \(hours)\(hour)" }
            return "\(days)\(day)"
        }

        if hours > 0 {
            if minutes > 0 { return "\(hours)\(hour) \(minutes)\(minute)" }
            return "\(hours)\(hour)"
        }

        return "\(max(minutes, 1))\(minute)"
    }
}

/// Has the reset we armed come round? A refill is announced off the window's own reset CLOCK rather
/// than off a percent jumping back to 100 — a reading can flicker to full for reasons that aren't a
/// reset (a partial response, the local session file standing in for the usage API), which is what
/// announced "quota refilled" mid-month on a 30-day ChatGPT Go window. `announced` pins the reset we
/// already told the user about, so a relaunch can't repeat it.
func refillIsDue(armed: Double, announced: Double, now: Double) -> Bool {
    armed > 0 && now >= armed && announced != armed
}

/// The reset to arm next, or nil to leave the current arming alone: only when nothing is armed, the
/// reset is still in the future, and it isn't the one already announced (so the data rolling forward
/// at reset time can't clobber a refill we still owe). An arming still in the future moves with a
/// reset that was pushed later — otherwise "quota renewed" fires at the old, now early time — but
/// only past `jitter`, so a reset clock wobbling by seconds doesn't rewrite it every poll.
func nextArmedReset(armed: Double, announced: Double, resetAt: Date?, now: Date,
                    jitter: TimeInterval = 60) -> Double? {
    guard let resetAt else { return nil }
    let stamp = resetAt.timeIntervalSince1970, nowStamp = now.timeIntervalSince1970
    guard stamp > nowStamp, stamp != announced else { return nil }
    if armed == 0 { return stamp }
    return armed > nowStamp && stamp > armed + jitter ? stamp : nil
}

/// Remaining-percent at which a long quota window counts as "running out". Anchored on the 7-day
/// week's 10%: a flat percent warns far too early on a longer window — 10% of a 30-day ChatGPT Go
/// quota is three days' worth of budget still in hand, announced as if the month were over. Scaling
/// by length puts the warning at a comparable time-to-empty instead, with a 5% floor so it can never
/// tighten to the point of arriving too late to act on. Windows at or under the base keep the base.
/// The Turkish locative ending a clock time takes ("22:40'ta", "13:00'te", "09:30'da"). It follows
/// the last number read aloud: the minutes, or the hour on the hour.
func turkishLocativeSuffix(hour: Int, minute: Int) -> String {
    let n = minute == 0 ? hour : minute
    let ones = ["da", "de", "de", "te", "te", "te", "da", "de", "de", "da"]   // sıfır, bir … dokuz
    let tens = ["da", "da", "de", "da", "ta", "de"]                         // –, on, yirmi, otuz, kırk, elli
    return n % 10 != 0 || n == 0 ? ones[n % 10] : tens[n / 10]
}

func lowQuotaThreshold(windowSeconds: TimeInterval?,
                       base: Int = 10,
                       baseWindow: TimeInterval = 7 * 86_400,
                       floor: Int = 5) -> Int {
    guard let windowSeconds, windowSeconds > baseWindow else { return base }
    return max(floor, Int((Double(base) * baseWindow / windowSeconds).rounded()))
}

/// A low warning sent while the service reported no reset is stored as 0. When a reset appears and
/// the quota is still low, that warning belongs to this window: adopt the reset, or the same balance
/// warns twice. If the quota has recovered by then the old warning is over: forget it, or it would
/// swallow the first real warning of the next low spell.
func lowWarnedResetOnceKnown(lastWarnedReset: Double?, resetStamp: Double, isLow: Bool, now: Double) -> Double? {
    guard lastWarnedReset == 0, resetStamp > now else { return lastWarnedReset }
    return isLow ? resetStamp : nil
}

/// Should the low-quota warning fire? Once per window, keyed on the reset it belongs to. Codex's
/// 5-hour `reset_at` drifts forward WITHIN a window (it's anchored on usage, not on a fixed clock),
/// so plain "stamp changed" re-warned every poll while the quota sat at zero. A reset we've already
/// warned about that hasn't come round yet means we're still inside that same window: stay quiet
/// until it passes. A service reporting no reset at all stores 0 and warns once, as before.
func lowAlertIsDue(lastWarnedReset: Double?, resetStamp: Double, now: Double) -> Bool {
    guard let last = lastWarnedReset else { return true }
    return last > 0 && last != resetStamp && last <= now
}
