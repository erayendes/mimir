import CryptoKit
import Foundation
import Security
import LocalAuthentication

extension LiveUsageDataSource {
    /// Claude's cards. Claude Code's login comes first: it is the account the user works in, and its
    /// profile names the e-mail and plan. Claude.app's session serves that same card when the app is
    /// signed in to the same organization — it is the one source of the reset passes, and it never
    /// prompts — and becomes its own "Claude Desktop" card when the app is on another account.
    /// Without a CLI login the app's session is the Claude card, as before.
    func fetchClaudeCards(userInitiated: Bool) async -> [ServiceStatus] {
        let cli = Self.claudeAccount(configFile: MimirStatusLineHook.claudeConfigFile)
        // A switched CLI login drops the previous account's cache before anything reads it.
        if let org = cli?.org { noteClaudeAccount(org) }
        let desktopSnapshot = { () -> ServiceStatus? in
            guard let cli else { return nil }
            let snapshot = self.loadSnapshot(for: Self.claudeDesktopCardName, iconName: "claude")
            guard let card = Self.otherAccountCard(snapshot, cliOrg: cli.org) else {
                // Not provably another account: a ghost of the CLI's own login, so it goes for good.
                if snapshot != nil { try? FileManager.default.removeItem(at: self.snapshotURL(for: Self.claudeDesktopCardName)) }
                return nil
            }
            return card
        }

        if let cached = readClaudeUsageCache(maxAge: 5 * 60, writtenThisSession: true) {
            let account = cli == nil ? loadSnapshot(for: "Claude", iconName: "claude")?.account : nil
            let main = buildClaudeStatus(from: cached, note: "oauth usage cache")
                .withAccount(account).withCooldownHint(0)
            return [main] + [desktopSnapshot()].compactMap { $0 }
        }

        // One-time grant for "Claude Safe Storage" (which, unlike Claude Code's item, isn't rewritten,
        // so the grant sticks and later reads are silent).
        let desktop = await fetchClaudeDesktopWebUsage(userInitiated: userInitiated, cliOrg: cli?.org)
        if let desktop, desktop.sameAccount {
            // The app is back on the CLI's account: its separate card goes.
            try? FileManager.default.removeItem(at: snapshotURL(for: Self.claudeDesktopCardName))
            return [desktop.status]
        }
        let main = await fetchClaude(userInitiated: userInitiated, cliOrg: cli?.org)
        return [main] + [desktop?.status ?? desktopSnapshot()].compactMap { $0 }
    }

    /// Claude.app's last-known separate card, kept only while it names an organization other than
    /// the CLI's. Shown while claude.ai can't be asked (Cloudflare, a 429, an unread cookie), a
    /// snapshot without one (every one saved before the organization was kept) or of the CLI's own organization was the
    /// same login twice: a second "Claude · Team" option in the widget, with no e-mail, showing
    /// the first one's numbers. Pure → unit-testable.
    static func otherAccountCard(_ card: ServiceStatus?, cliOrg: String?) -> ServiceStatus? {
        guard let cliOrg, let org = card?.account?.org, org != cliOrg else { return nil }
        return card
    }

    /// The login a Claude Code config holds, from its `.claude.json` profile — no keychain, no
    /// network. nil when the config has no signed-in account.
    static func claudeAccount(configFile: URL) -> AccountInfo? {
        guard let data = try? Data(contentsOf: configFile),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let oauth = root["oauthAccount"] as? [String: Any] else { return nil }
        return claudeAccount(oauthAccount: oauth)
    }

    static func claudeAccount(oauthAccount o: [String: Any]) -> AccountInfo? {
        let user = o["accountUuid"] as? String, org = o["organizationUuid"] as? String
        guard user != nil || org != nil else { return nil }
        // Claude Code writes the plan's own name ("Ultra") when it knows it; that beats deriving one.
        return AccountInfo(plan: (o["planDisplayName"] as? String).flatMap { $0.isEmpty ? nil : $0 }
                               ?? AccountInfo.claudePlan(o["organizationType"] as? String,
                                                         rateLimitTier: o["organizationRateLimitTier"] as? String)
                               ?? org.flatMap { UserDefaults.standard.string(forKey: claudePlanKey($0)) },
                           email: o["emailAddress"] as? String,
                           id: "\(user ?? "-")|\(org ?? "-")", org: org)
    }

    /// Claude Code's own login: the usage cache, the statusLine hook, then its OAuth token.
    /// `userInitiated` gates the interactive fallback for Claude Code's own keychain item.
    /// The `/usr/bin/security` read is prompt-free; a background tick cannot use a prompting fallback.
    /// `cliOrg` is the login's organization; without one, Claude.app's OAuth token stands in.
    func fetchClaude(userInitiated: Bool, cliOrg: String?) async -> ServiceStatus {
        // No CLI login: Claude.app's own OAuth token, for when claude.ai's web API won't answer.
        if cliOrg == nil, let desktop = await fetchClaudeDesktopOAuthUsage() {
            return desktop
        }

        // When Claude Code's prompt-free statusLine hook is fresh it already carries the live
        // session/weekly numbers, so a routine open need not reach the keychain fallback.
        // Claude Code wipes its item's ACL on every token refresh, so our "Always Allow" doesn't
        // survive — an interactive fallback could then re-pop the dialog after a refresh.
        // Gate the prompt behind "no fresh hook": while the hook covers us we do silent reads only, so
        // an interactive fallback is possible only when the hook can't cover us (Claude Code idle).
        let hookFresh = readClaudeHookUsage(maxAge: 30 * 60) != nil

        // Reuse the in-memory token while it's comfortably valid, so keychain data is read only at
        // launch and around token expiry, not every refresh.
        var tokenInfo = await Self.claudeTokenCache.get()
        let needsKeychain = tokenInfo.map { $0.expiresAt.map { $0.timeIntervalSinceNow <= 300 } ?? false } ?? true

        if needsKeychain {
            guard let read = readClaudeTokenInfo(userInitiated: userInitiated && !hookFresh) else {
                // No prompt-free source had a usable token. A background tick cannot use the
                // interactive fallback; opening Mimir (a user action) may try it.
                let note = userInitiated
                    ? String(localized: "claude token missing")
                    : String(localized: "open Claude Code to refresh Claude")
                return claudeFailure(note: note)
            }
            tokenInfo = read

            // Mimir does NOT refresh Claude Code's OAuth token. Anthropic rotates the refresh token
            // single-use, so refreshing here consumes the token Claude Code still holds and logs it
            // out. We only READ whatever token Claude Code currently has and use it while valid;
            // once it's actually expired, Claude Code refreshes it on its own next use — Mimir just
            // asks the user to open it. ponytail: not our token to rotate — read-only is the safe
            // posture (the 30s buffer keeps a token from dying mid-request).
            if let exp = read.expiresAt, exp.timeIntervalSinceNow <= 30 {
                // Token is dead — but DON'T arm a fetch cooldown. The cooldown makes the store skip
                // fetchClaude entirely (LiveUsageDataSource: `skip.contains("Claude")` → snapshotOrFallback),
                // and with it the prompt-free hook read — which froze the card on a stale snapshot even
                // after Claude Code wrote fresh hook numbers. We make NO network call with a dead token,
                // so there's nothing to rate-limit; fall straight to claudeFailure, which reads the fresh
                // hook every tick and shows live session/weekly numbers without a prompt.
                return claudeFailure(note: read.expiredNote, staleNote: read.expiredNote, expired: true)
            }
            await Self.claudeTokenCache.set(tokenInfo)
            // Mirror the access token into Mimir's own keychain item so the next background tick can
            // reuse it without prompting (see cacheMimirClaudeToken — access token only, no refresh).
            if let tokenInfo { cacheMimirClaudeToken(tokenInfo) }
        }

        guard let token = tokenInfo else {
            return claudeFailure(note: String(localized: "claude token missing"))
        }

        var req = URLRequest(url: URL(string: "https://api.anthropic.com/api/oauth/usage")!, timeoutInterval: 10)
        req.setValue("Bearer \(token.accessToken)", forHTTPHeaderField: "Authorization")
        req.setValue("oauth-2025-04-20", forHTTPHeaderField: "anthropic-beta")

        do {
            let (data, response) = try await URLSession.shared.data(for: req)
            guard let http = response as? HTTPURLResponse else {
                return claudeFailure(note: "claude no http response", failure: .network)
            }
            guard 200 ... 299 ~= http.statusCode else {
                // A rejected token is likely stale (rotated out by Claude Code); drop both caches so
                // the next refresh re-reads a fresh token instead of replaying the dead one. Dropping
                // Mimir's own cache may hold the rejected token; keeping it would 401 on every tick
                // instead of trying the fresh Claude Code keychain data.
                if http.statusCode == 401 || http.statusCode == 403 {
                    await Self.claudeTokenCache.set(nil)
                    deleteMimirClaudeToken()
                }
                // Back off on rate limiting so we stop pounding a 429ing endpoint.
                let cooldown: TimeInterval? = http.statusCode == 429 ? (retryAfterSeconds(http) ?? 15 * 60) : nil
                let failure: QuotaFetchFailure = switch http.statusCode {
                case 401, 403: .loginRequired
                case 429: .rateLimited
                default: .network
                }
                return claudeFailure(note: "claude http \(http.statusCode)", failure: failure).withCooldownHint(cooldown)
            }
            guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  Self.claudeHasQuota(root) else {
                return claudeFailure(note: "claude response parse fail", failure: .invalidResponse)
            }
            let cachedRoot = writeClaudeUsageCache(data) ?? root
            if Self.claudeAccount(configFile: MimirStatusLineHook.claudeConfigFile)?.plan == nil {
                await rememberClaudePlan(token.accessToken)
            }
            let status = buildClaudeStatus(from: cachedRoot, note: "oauth usage api")
            saveSnapshot(status)
            return status.withCooldownHint(0)   // live success → clear any cooldown
        } catch {
            return claudeFailure(note: "claude request failed", failure: .network)
        }
    }

    /// Claude's live fetch failed — show last-known data instead of vanishing: the still-valid
    /// 24h usage cache, else the persisted snapshot (dimmed when its windows have reset), else
    /// the hidden unavailable card (only when nothing was ever cached).
    private func claudeFailure(note: String, staleNote: String = String(localized: "out of date"),
                               expired: Bool = false, failure: QuotaFetchFailure? = nil) -> ServiceStatus {
        // Prompt-free statusLine hook first — the live session/weekly numbers Claude Code itself
        // renders, available without a token, so a background tick whose Mimir token cache expired (or
        // any live-fetch failure) stays fresh instead of showing the Claude Code prompt. Fresher
        // than the 24h cache/snapshot below, so it wins.
        if let hook = readClaudeHookUsage(maxAge: 30 * 60) {
            let card = claudeCardFromHook(hook, cached: readClaudeUsageCache(maxAge: 24 * 60 * 60) ?? [:],
                                          plan: Self.claudeAccount(configFile: MimirStatusLineHook.claudeConfigFile)?.plan)
            saveSnapshot(card)
            return card
        }
        let card = claudeLastKnown(note: note, staleNote: staleNote)
        // An expired login can't refresh these numbers until Claude Code renews it: grey, however
        // much of the windows is still left.
        let result = expired && card.isAvailable ? card.markedNeedsLogin(staleNote) : card
        let known = Self.claudeAccount(configFile: MimirStatusLineHook.claudeConfigFile) != nil
        let reason = Self.claudeFailureReason(failure, known: known,
                                              loginRequired: expired || card.isAvailable || card.isStale)
        return result.withFetchFailure(reason)
    }

    /// Without a token only a Claude known on this Mac fails (never installed → nil); a user-initiated and a
    /// background refresh get the same answer, or opening the popover would reset the report throttle.
    static func claudeFailureReason(_ failure: QuotaFetchFailure?, known: Bool,
                                    loginRequired: Bool) -> QuotaFetchFailure? {
        failure ?? (loginRequired ? .loginRequired : known ? .unavailable : nil)
    }

    private func claudeLastKnown(note: String, staleNote: String) -> ServiceStatus {
        // Recent cache → normal card (seed a snapshot so the cooldown/skip path can serve it too).
        // This is a failure fallback, so reset-classify it (`live: false`): a window that refilled
        // since this cache was written shouldn't show a phantom percent.
        if let cached = readClaudeUsageCache(maxAge: 24 * 60 * 60) {
            let status = buildClaudeStatus(from: cached, note: note, live: false)
            saveSnapshot(status, live: false)
            return status
        }
        // Persisted snapshot, else an older cache trusted by reset time (windows still within their
        // reset show dimmed; refilled windows are blanked) — seeded as a snapshot for next time.
        if let snap = loadSnapshot(for: "Claude", iconName: "claude", staleNote: staleNote) {
            return snap
        }
        if let stale = claudeCardFromStaleCache(staleNote: staleNote) {
            saveSnapshot(stale, live: false)
            return stale
        }
        return unavailableService(name: "Claude", iconName: "claude", models: [], note: note)
    }

    /// Build a Claude card from the cache at any age, trusting each window by its reset time, so a
    /// still-valid weekly number survives even when the 24h cache window and the token have lapsed.
    private func claudeCardFromStaleCache(staleNote: String) -> ServiceStatus? {
        guard let root = readClaudeUsageCacheRaw() else { return nil }
        let full = buildClaudeStatus(from: root, note: "snapshot")
        return staleClassifiedCard(
            name: "Claude", iconName: "claude",
            sessionPct: full.sessionRemainingPercent, sessionReset: full.sessionResetAt,
            weeklyPct: full.weeklyRemainingPercent, weeklyReset: full.weeklyResetAt,
            models: full.models, freshNote: "snapshot", staleNote: staleNote)
    }

    /// Parse an HTTP `Retry-After` header (delta-seconds or HTTP-date) into a backoff interval.
    func retryAfterSeconds(_ http: HTTPURLResponse) -> TimeInterval? {
        guard let raw = http.value(forHTTPHeaderField: "Retry-After")?
            .trimmingCharacters(in: .whitespaces), !raw.isEmpty else { return nil }
        if let secs = TimeInterval(raw) { return max(0, secs) }
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "en_US_POSIX")
        fmt.timeZone = TimeZone(identifier: "GMT")
        fmt.dateFormat = "EEE, dd MMM yyyy HH:mm:ss zzz"
        return fmt.date(from: raw).map { max(0, $0.timeIntervalSinceNow) }
    }

    /// Build a Claude card from the usage JSON. `live` (the API success path and the <5 min cache)
    /// trusts the percents as-is; the stale fallbacks (24h cache / snapshot) pass `live: false` to
    /// reset-classify — there a window whose reset has passed is blanked because it really refilled.
    func buildClaudeStatus(from root: [String: Any], note: String, live: Bool = true,
                           name: String = "Claude") -> ServiceStatus {
        let fiveHour = mergeClaudeWindows(root: root, baseKey: "five_hour")
        let sevenDay = mergeClaudeWindows(root: root, baseKey: "seven_day")

        // Per-model weekly rows (e.g. "Fable") now come from the `limits` array, keyed by
        // `scope.model.display_name` — not the old flat `seven_day_<model>` keys, which the API
        // has stopped populating (they read back as null). Reading the array generically means a
        // new model tier shows up with no code change, instead of needing another hardcoded key
        // every time Anthropic ships one.
        var models: [ModelStatus] = claudeScopedModelRows(root["limits"], weeklyResetAt: sevenDay.resetAt)
        models.append(contentsOf: claudeResetGrantRows(root))
        models.append(contentsOf: claudeDollarCreditRows(root))
        if let billing = claudeBillingRow(root) {
            models.append(billing)
        }

        // A window the plan doesn't have stays nil — no capsule, no number. Read as "nothing used"
        // it showed a full weekly bar for a Team seat that has no weekly limit at all.
        let sessionPct = fiveHour.utilization.map { remainingPercent(fromUsed: $0) }
        let weeklyPct = sevenDay.utilization.map { remainingPercent(fromUsed: $0) }

        // Live data is authoritative: trust the percents even if a window's reset has *just* lapsed.
        // Right after a 5-hour boundary the API briefly returns the old window's `resets_at` (already
        // past) before rolling to the next; reset-classifying that — as we do for genuinely stale
        // cache — would blank the whole session, so Claude's card and widget vanish for a few minutes.
        if live {
            return ServiceStatus(
                name: name, iconName: "claude",
                sessionResetAt: fiveHour.resetAt, weeklyResetAt: sevenDay.resetAt,
                sessionRemainingPercent: sessionPct, weeklyRemainingPercent: weeklyPct,
                models: models, isAvailable: true, statusNote: note)
        }

        // Stale fallback: a window whose reset has already passed is blanked (it refilled) rather than
        // shown as if current.
        return staleClassifiedCard(
            name: name, iconName: "claude",
            sessionPct: sessionPct, sessionReset: fiveHour.resetAt,
            weeklyPct: weeklyPct, weeklyReset: sevenDay.resetAt,
            models: models, freshNote: note, staleNote: note)
            ?? unavailableService(name: name, iconName: "claude", models: [], note: note)
    }
    /// One row per weekly-scoped model in the `limits` array (e.g. `{"kind": "weekly_scoped",
    /// "group": "weekly", "percent": 66, "scope": {"model": {"display_name": "Fable"}}}`). The
    /// array is already presentation-ordered by the API, so rows are emitted in that order. When a
    /// scoped entry omits its own `resets_at`, fall back to the account-wide weekly reset since they
    /// reset together (mirrors the old Sonnet-specific fallback).
    private func claudeScopedModelRows(_ raw: Any?, weeklyResetAt: Date?) -> [ModelStatus] {
        guard let limits = raw as? [[String: Any]] else { return [] }
        return limits.compactMap { entry -> ModelStatus? in
            guard entry["group"] as? String == "weekly",
                  let scope = entry["scope"] as? [String: Any],
                  let model = scope["model"] as? [String: Any],
                  let displayName = model["display_name"] as? String else { return nil }
            let percent = doubleValue(entry["percent"]) ?? 0
            let resetAt = (entry["resets_at"] as? String).flatMap(parseISO8601) ?? weeklyResetAt
            return ModelStatus(name: displayName, remainingPercent: remainingPercent(fromUsed: percent), resetAt: resetAt)
        }
    }

    /// Usage-limit reset grants — the "Resets" card on claude.ai: a one-shot pass that clears the
    /// spent five-hour and weekly windows, with its own expiry. This is Codex's renewal credit in
    /// all but name, so it carries the same heading and the same icon: one thing, named once,
    /// wherever it comes from.
    ///
    /// Only the desktop path carries this (`ClaudeDesktopSession` asks for `?cedar_ember=1`); the
    /// CLI's endpoint gates the same field behind Claude Code's own User-Agent, so on that path the
    /// key is simply absent and no row appears.
    ///
    /// A grant is listed only while it can actually be used: unspent, unexpired and not paused.
    /// `usable_now` is the API's own verdict and wins when present — a grant can be withheld for
    /// reasons we don't model (a cooldown, a limit that must be hit first) and guessing past that
    /// would promise the user something the button won't honour.
    func claudeResetGrantRows(_ root: [String: Any], now: Date = Date()) -> [ModelStatus] {
        guard let cedar = root["cedar_ember"] as? [String: Any],
              let grants = cedar["grants"] as? [[String: Any]] else { return [] }
        // Models with their own weekly row ("Fable"): a grant that names one in its label gives
        // back that model's usage only.
        let scopedModels = (root["limits"] as? [[String: Any]] ?? []).compactMap {
            (($0["scope"] as? [String: Any])?["model"] as? [String: Any])?["display_name"] as? String
        }

        return grants.compactMap { grant -> (date: Date, rows: [ModelStatus])? in
            let left = (doubleValue(grant["resets_left"])).map(Int.init) ?? 0
            guard left > 0, grant["paused"] as? Bool != true else { return nil }
            guard let endsAt = (grant["ends_at"] as? String).flatMap(parseISO8601), endsAt > now else { return nil }
            if let usable = grant["usable_now"] as? Bool, !usable { return nil }

            // One line per usable reset, shaped exactly like Codex's renewal credits: the date it
            // lapses on the left, a live countdown to that date on the right. A grant holding two
            // passes draws two lines for the same reason Codex does — a line is a pass you can
            // still spend, and a count tucked into one line reads as a quantity, not as two things
            // you could use on two different days.
            // One line per pass. The chip above them carries the count; these carry the dates.
            // Each line also says what it gives back: a grant that clears the weekly window resets
            // the week, otherwise it is the model its label names. `type` is "full" for both.
            let date = Self.shortDateFormatter.string(from: endsAt)
            let label = grant["label"] as? String ?? ""
            let kind = (grant["clears"] as? [String])?.contains("seven_day") == true
                ? String(localized: "Weekly")
                : scopedModels.first { label.contains($0) }
            let name = kind.map { "\($0) · \(date)" } ?? date
            return (endsAt, (0 ..< left).map { _ in
                ModelStatus(name: name, remainingPercent: 0, resetAt: endsAt,
                            valueText: TimeFormatter.duration(from: endsAt.timeIntervalSince(now)),
                            symbol: "plus.circle",
                            groupLabel: String(localized: "Renewal credit"))
            })
        }
        // Soonest to expire first: the one you'd lose next is the one worth seeing.
        .sorted { $0.date < $1.date }
        .flatMap(\.1)
    }

    /// Dollar-denominated credit windows — Claude Code's usage panel calls the one that exists today
    /// "Cloud session credits" ($250, expiring on its own date, spent before the plan's own quota).
    ///
    /// The usage response carries these under rotating internal code names (`iguana_necktie` at the
    /// time of writing, alongside a dozen other codenamed keys that are null for most accounts), so
    /// matching by name would break the first time Anthropic renames one — and a new credit type
    /// would need a code change to appear at all. What identifies them is their shape: a top-level
    /// object carrying a `limit_dollars`. Reading the shape means any such credit shows up on its
    /// own, and a renamed one keeps working.
    func claudeDollarCreditRows(_ root: [String: Any]) -> [ModelStatus] {
        // Sorted by key so two credits never swap places between refreshes for no reason.
        root.keys.sorted().compactMap { key -> ModelStatus? in
            guard let obj = root[key] as? [String: Any],
                  let limit = doubleValue(obj["limit_dollars"]), limit > 0 else { return nil }
            // Prefer the API's own remaining figure; fall back to limit − used so a response that
            // ships only one of the two still reads correctly.
            let remaining = doubleValue(obj["remaining_dollars"])
                ?? limit - (doubleValue(obj["used_dollars"]) ?? 0)
            // Whole dollars: cents push the row past its width and say nothing at this scale.
            let text = "\(formattedMoney(remaining.rounded(), currency: "USD")) / \(formattedMoney(limit.rounded(), currency: "USD"))"
            // One row: the name carries the date it lapses, the value carries what's left. No
            // group heading — a single credit doesn't need a section to sit under.
            let expiry = (obj["resets_at"] as? String).flatMap(parseISO8601)
            let label = String(localized: "Cloud credit")
            let name = expiry.map { "\(label) \(Self.shortDateFormatter.string(from: $0))" } ?? label
            return ModelStatus(name: name, remainingPercent: 0, resetAt: nil,
                               valueText: text, isLow: remaining <= 0, symbol: "cloud")
        }
    }

    /// Billing/credits row. Prefers the new `spend` object (richer: cap, balance, auto_reload,
    /// disclaimer) and falls back to the legacy `extra_usage` shape for accounts the API hasn't
    /// migrated yet — both are read defensively since neither's rollout is guaranteed complete.

    /// Money as the symbol plus the amount ("$18.40"), which reads shorter than "18.40 USD" in a row
    /// that has to fit a used/limit pair. A currency with no known symbol keeps its code ("TRY 18.40"),
    /// so an unfamiliar one is still unambiguous. Whole amounts drop the ".00".
    func formattedMoney(_ value: Double, currency: String) -> String {
        let whole = value.truncatingRemainder(dividingBy: 1) == 0
        guard !currency.isEmpty else { return whole ? String(Int(value)) : String(format: "%.2f", value) }
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.currencyCode = currency
        f.locale = Locale(identifier: "en_US")
        f.maximumFractionDigits = whole ? 0 : 2
        return f.string(from: NSNumber(value: value)) ?? "\(value) \(currency)"
    }

    private func claudeBillingRow(_ root: [String: Any]) -> ModelStatus? {
        if let spend = root["spend"] as? [String: Any], spend["enabled"] as? Bool == true {
            return claudeSpendBillingRow(spend)
        }
        return claudeLegacyBillingRow(root["extra_usage"])
    }

    private func claudeSpendBillingRow(_ spend: [String: Any]) -> ModelStatus? {
        guard let usedObj = spend["used"] as? [String: Any] else { return nil }
        let exponent = (usedObj["exponent"] as? Int) ?? 2
        let scale = pow(10, Double(exponent))
        let used = (doubleValue(usedObj["amount_minor"]) ?? 0) / scale
        let cur = (usedObj["currency"] as? String)?.uppercased() ?? ""
        let limit = (spend["limit"] as? [String: Any]).flatMap { doubleValue($0["amount_minor"]) }.map { $0 / scale }
        func money(_ v: Double) -> String { formattedMoney(v, currency: cur) }
        let text = limit.map { "\(money(used)) / \(money($0))" } ?? money(used)
        let util = doubleValue(spend["percent"]) ?? (limit.map { $0 > 0 ? used / $0 * 100 : 0 } ?? 0)
        // Prefer the API's own judgement when it ships one; otherwise the 80%-of-cap heuristic.
        let low = (spend["severity"] as? String)
            .map { !["none", "normal", "ok"].contains($0.lowercased()) } ?? (util >= 80)
        return ModelStatus(name: String(localized: "Spending"), remainingPercent: 0, resetAt: nil,
                           valueText: text, isLow: low, symbol: "dollarsign.circle")
    }

    private func claudeLegacyBillingRow(_ raw: Any?) -> ModelStatus? {
        guard let e = raw as? [String: Any], e["is_enabled"] as? Bool == true else { return nil }
        let used = doubleValue(e["used_credits"]) ?? 0
        let limit = doubleValue(e["monthly_limit"])
        let cur = (e["currency"] as? String).map { $0.uppercased() } ?? ""
        func money(_ v: Double) -> String { formattedMoney(v, currency: cur) }
        let text = limit.map { "\(money(used)) / \(money($0))" } ?? money(used)
        let util = doubleValue(e["utilization"]) ?? (limit.map { $0 > 0 ? used / $0 * 100 : 0 } ?? 0)
        return ModelStatus(name: String(localized: "Spending"), remainingPercent: 0, resetAt: nil,
                           valueText: text, isLow: util >= 80, symbol: "dollarsign.circle")
    }
    private func mergeClaudeWindows(root: [String: Any], baseKey: String) -> (utilization: Double?, resetAt: Date?) {
        var bestUtil: Double?
        var resetDates: [Date] = []
        for (k, raw) in root where k == baseKey || k.hasPrefix("\(baseKey)_") {
            guard let obj = raw as? [String: Any] else { continue }
            bestUtil = max(bestUtil ?? 0, obj["utilization"] as? Double ?? 0)
            if let resetRaw = obj["resets_at"] as? String, let date = parseISO8601(resetRaw) {
                resetDates.append(date)
            }
        }
        return (bestUtil, resetDates.sorted().first)
    }
    struct ClaudeToken: Equatable {
        let accessToken: String
        let expiresAt: Date?   // nil when the source is a bare token with no expiry metadata
        /// Claude Code holds a refresh token for it: once this one runs out, opening Claude Code renews
        /// it, no new login needed.
        var renewable = false

        /// What a card whose token ran out should say: open Claude Code when it can renew the token,
        /// log in again when it can't.
        var expiredNote: String {
            renewable ? String(localized: "token expired — open Claude Code")
                      : String(localized: "token expired — run /login in Claude Code")
        }
    }

    /// Pick which Claude token to use from the available sources, in prompt-free-first order:
    ///   1. the on-disk credential file (`file`) — no keychain prompt;
    ///   2. Mimir's own cached access token (`mimirCache`) — only while it still has more than
    ///      5 minutes of validity (it carries no refresh token, so a near-dead one is useless);
    ///   3. Claude Code's keychain item (`keychain`) — interactive fallback only on a user action.
    /// `mimirCache` and `keychain` are closures so a source is touched only if it's actually reached
    /// — in particular keychain data is never read when an earlier source suffices.
    /// Pure: the ordering/gating rules are testable without the filesystem, the keychain, or the clock.
    static func selectClaudeToken(
        file: ClaudeToken?,
        userInitiated: Bool,
        now: Date,
        mimirCache: () -> ClaudeToken?,
        silentKeychain: () -> ClaudeToken?,
        keychain: () -> ClaudeToken?
    ) -> ClaudeToken? {
        if let file { return file }
        if let cached = mimirCache(), let exp = cached.expiresAt, exp.timeIntervalSince(now) > 300 {
            return cached
        }
        // Try /usr/bin/security first, then an interaction-not-allowed in-process read.
        if let silent = silentKeychain() { return silent }
        // Only the in-process fallback here may show the dialog, so reserve it for a user action.
        guard userInitiated else { return nil }
        return keychain()
    }

    /// In-memory cache of the Claude OAuth token so the keychain is read only at launch and around
    /// token expiry — not on every refresh. The "Claude Code-credentials" item is owned by Claude
    /// Code, which resets the item's ACL each time it rewrites the entry on its own token refresh;
    /// an in-process fallback may therefore re-trigger the permission prompt. Mirroring Claude
    /// Code's own "read once, reuse" behaviour keeps that prompt rare. An actor because refreshes
    /// run off the main thread.
    private actor ClaudeTokenCache {
        private var token: ClaudeToken?
        func get() -> ClaudeToken? { token }
        func set(_ value: ClaudeToken?) { token = value }
    }
    private static let claudeTokenCache = ClaudeTokenCache()

    /// Read the Claude Code OAuth token plus its expiry, wiring the live sources (file, Mimir's own
    /// cache, Claude Code's keychain item) into `selectClaudeToken`, which holds the prompt-free-first
    /// ordering and the user-action gate. The interactive keychain fallback is a closure, so
    /// it's reached only when no earlier source has a usable token and the read is user-initiated.
    /// `expiresAt` drives whether `fetchClaude` refreshes before calling the usage API.
    private func readClaudeTokenInfo(userInitiated: Bool) -> ClaudeToken? {
        Self.selectClaudeToken(
            file: readClaudeCredentialFileToken(),
            userInitiated: userInitiated,
            now: Date(),
            mimirCache: { readMimirClaudeToken() },
            silentKeychain: {
                guard let raw = readClaudeKeychainItem(interactive: false) else { return nil }
                return parseClaudeToken(raw.trimmingCharacters(in: .whitespacesAndNewlines))
            },
            keychain: {
                guard let raw = readClaudeKeychainItem(interactive: true) else { return nil }
                return parseClaudeToken(raw.trimmingCharacters(in: .whitespacesAndNewlines))
            })
    }

    /// Claude Code's statusLine hook writes its own session JSON — including the official 5h/7d
    /// rate-limit numbers it already fetched server-side — to `~/.claude/mimir-usage.json` on every
    /// render (see `MimirStatusLineHook`). Reading that file is the prompt-free primary source for the
    /// session/weekly windows: no keychain, no token, no network. Returns nil when the file is absent,
    /// older than `maxAge`, malformed, or carries no `rate_limits` at all (older Claude Code / no
    /// subscription limits). Either window inside may still be individually nil — Anthropic's own
    /// statusline docs confirm `five_hour`/`seven_day` can each be independently absent (no session yet
    /// this launch, a Team-plan account that never gets `rate_limits`, or a window Claude Code has
    /// already dropped once its `resets_at` passed) — the caller (`claudeCardFromHook`) fills in
    /// whichever one is missing from the existing usage cache instead of losing the whole reading. Note
    /// `resets_at` here is epoch SECONDS (a number), unlike the OAuth API's ISO string.
    func readClaudeHookUsage(maxAge: TimeInterval, path: String = MimirStatusLineHook.usagePath)
        -> (five: (used: Double, reset: Date?)?, seven: (used: Double, reset: Date?)?)? {
        let url = URL(fileURLWithPath: path)
        guard let vals = try? url.resourceValues(forKeys: [.contentModificationDateKey]),
              let mtime = vals.contentModificationDate,
              Date().timeIntervalSince(mtime) <= maxAge,
              let data = try? Data(contentsOf: url),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        return Self.parseHookRateLimits(root)
    }

    /// Pure: pull the 5h/7d windows out of a statusLine JSON root. `resets_at` is epoch SECONDS.
    /// Returns nil only when `rate_limits` itself is missing; either window inside it may still come
    /// back nil on its own (see `readClaudeHookUsage`) as long as at least one is present. Testable
    /// without the filesystem.
    static func parseHookRateLimits(_ root: [String: Any])
        -> (five: (used: Double, reset: Date?)?, seven: (used: Double, reset: Date?)?)? {
        guard let limits = root["rate_limits"] as? [String: Any] else { return nil }
        func window(_ key: String) -> (used: Double, reset: Date?)? {
            guard let obj = limits[key] as? [String: Any],
                  let used = doubleFromJSON(obj["used_percentage"]) else { return nil }
            let reset = doubleFromJSON(obj["resets_at"]).map { Date(timeIntervalSince1970: $0) }
            return (used, reset)
        }
        let five = window("five_hour")
        let seven = window("seven_day")
        guard five != nil || seven != nil else { return nil }
        return (five, seven)
    }

    /// A JSON number (or numeric string) as Double — free function so `parseHookRateLimits` can stay
    /// `static` (the instance `doubleValue` isn't reachable from a static context).
    static func doubleFromJSON(_ any: Any?) -> Double? {
        if let n = any as? NSNumber { return n.doubleValue }
        if let s = any as? String { return Double(s) }
        return nil
    }

    /// A second Claude Code login (`ExtraAccount`). Its status line hook file is prompt-free, but
    /// Claude Code only renders a status line in an interactive session (a login driven by `claude -p`
    /// never writes it) and it carries no per-model limits. So the login's own keychain item serves
    /// the API too, under the main card's rules: security first, interactive fallback only on a
    /// user action and only when no fresh hook covers us. Then the snapshot.
    func fetchClaudeExtraAccount(name: String, dir: URL, userInitiated: Bool,
                                 accountID: String? = nil) async -> ServiceStatus {
        let service = Self.claudeKeychainService(forConfigDir: dir.path)
        let hookPath = dir.appendingPathComponent("mimir-usage.json").path
        // Mimir's own copy of this login's access token avoids repeat keychain reads and any
        // interactive fallback on every open.
        let mirror = "\(Self.mimirClaudeKeychainService)-\(service)"
        // Another login in the same dir: the previous one's token, hook and snapshot would show its
        // numbers under the new login's name, so they go before anything reads them.
        if await Self.extraTokenCache.switched(service, to: accountID) {
            await Self.extraTokenCache.set(service, nil)
            deleteMimirClaudeToken(service: mirror)
            try? FileManager.default.removeItem(atPath: hookPath)
            try? FileManager.default.removeItem(at: snapshotURL(for: name))
        }
        let hook = readClaudeHookUsage(maxAge: 30 * 60, path: hookPath)

        // Opening Mimir also asks the API, for what the hook lacks (Fable's own weekly, say).
        var expired = false
        var expiredNote = String(localized: "token expired — run /login in Claude Code")
        if hook == nil || userInitiated {
            var token = await Self.extraTokenCache.get(service)
                ?? readMimirClaudeToken(service: mirror).flatMap { ($0.expiresAt?.timeIntervalSinceNow ?? 0) > 300 ? $0 : nil }
            if token.map({ ($0.expiresAt?.timeIntervalSinceNow ?? 0) <= 300 }) ?? true {
                let raw = readClaudeKeychainItem(interactive: false, service: service)
                    ?? (userInitiated && hook == nil
                        ? readClaudeKeychainItem(interactive: true, service: service) : nil)
                let parsed = raw.flatMap { parseClaudeToken($0.trimmingCharacters(in: .whitespacesAndNewlines)) }
                expired = parsed.map { ($0.expiresAt?.timeIntervalSinceNow ?? 0) <= 30 } ?? false
                if let parsed { expiredNote = parsed.expiredNote }
                token = expired ? nil : parsed
                await Self.extraTokenCache.set(service, token)
                if let token { cacheMimirClaudeToken(token, service: mirror) }
            }
            if let token {
                if let root = await fetchClaudeOAuthUsage(token.accessToken) {
                    if Self.claudeAccount(configFile: dir.appendingPathComponent(".claude.json"))?.plan == nil {
                        await rememberClaudePlan(token.accessToken)
                    }
                    let status = buildClaudeStatus(from: root, note: "oauth usage api", name: name)
                    saveSnapshot(status)
                    return status
                }
                await Self.extraTokenCache.set(service, nil)
                deleteMimirClaudeToken(service: mirror)
            }
        }

        if let hook {
            // The hook's live windows, with the per-model rows of the last full read carried over —
            // the main card's overlay, from this login's own snapshot.
            let status = ServiceStatus(
                name: name, iconName: "claude",
                sessionResetAt: hook.five?.reset, weeklyResetAt: hook.seven?.reset,
                sessionRemainingPercent: hook.five.map { remainingPercent(fromUsed: $0.used) },
                weeklyRemainingPercent: hook.seven.map { remainingPercent(fromUsed: $0.used) },
                models: loadSnapshot(for: name, iconName: "claude")?.models ?? [],
                isAvailable: true, statusNote: "statusline hook")
            saveSnapshot(status)
            return status
        }
        let note = expired ? expiredNote : String(localized: "out of date")
        let snapshot = loadSnapshot(for: name, iconName: "claude", staleNote: note)
        // An expired login can't refresh these numbers: grey until Claude Code renews it.
        let result = (expired ? snapshot?.markedNeedsLogin(note) : snapshot)
            ?? unavailableService(name: name, iconName: "claude", models: [])
        return result.withFetchFailure(expired ? .loginRequired : .unavailable)
    }

    static func claudePlanKey(_ org: String) -> String { "claude.plan.\(org)" }

    /// Claude Code writes the plan into its profile file only after its own profile fetch, so a
    /// fresh login can lack it — and the card shows no plan, and no way to its e-mail. Then ask the
    /// endpoint Claude Code asks, and remember the answer by organization.
    func rememberClaudePlan(_ accessToken: String) async {
        var req = URLRequest(url: URL(string: "https://api.anthropic.com/api/oauth/profile")!, timeoutInterval: 10)
        req.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        guard let (data, response) = try? await URLSession.shared.data(for: req),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let (org, plan) = Self.claudeProfilePlan(root) else { return }
        UserDefaults.standard.set(plan, forKey: Self.claudePlanKey(org))
    }

    /// The organization and plan in an `/api/oauth/profile` answer. Pure → unit-testable.
    static func claudeProfilePlan(_ root: [String: Any]) -> (org: String, plan: String)? {
        guard let org = root["organization"] as? [String: Any], let uuid = org["uuid"] as? String,
              let plan = AccountInfo.claudePlan(org["organization_type"] as? String,
                                                rateLimitTier: org["rate_limit_tier"] as? String) else { return nil }
        return (uuid, plan)
    }

    /// One GET of the OAuth usage endpoint; nil on any failure (the caller falls back to its snapshot).
    private func fetchClaudeOAuthUsage(_ accessToken: String) async -> [String: Any]? {
        var req = URLRequest(url: URL(string: "https://api.anthropic.com/api/oauth/usage")!, timeoutInterval: 10)
        req.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        req.setValue("oauth-2025-04-20", forHTTPHeaderField: "anthropic-beta")
        guard let (data, response) = try? await URLSession.shared.data(for: req),
              (response as? HTTPURLResponse).map({ 200 ... 299 ~= $0.statusCode }) == true else { return nil }
        return try? JSONSerialization.jsonObject(with: data) as? [String: Any]
    }

    /// Second logins' access tokens, by keychain service — read once, reused until near expiry.
    private actor ExtraTokenCache {
        private var tokens: [String: ClaudeToken] = [:]
        func get(_ service: String) -> ClaudeToken? { tokens[service] }
        func set(_ service: String, _ token: ClaudeToken?) { tokens[service] = token }

        private var accounts: [String: String] = [:]
        /// Records the login a dir holds; true when it differs from the one seen before.
        func switched(_ service: String, to account: String?) -> Bool {
            guard let account else { return false }
            defer { accounts[service] = account }
            return accounts[service].map { $0 != account } ?? false
        }
    }
    private static let extraTokenCache = ExtraTokenCache()

    /// Build Claude's card from the prompt-free statusLine hook. The fresh 5h/7d numbers come from the
    /// hook; the per-model rows (e.g. Fable) and the billing row are overlaid from the most recent
    /// OAuth usage cache (≤24h) so they still show — richer than the hook, and stale-safe because the
    /// hook's live session/weekly percents replace the cache's. When no recent cache exists, the card
    /// shows session/weekly only. ponytail: overlaid per-model rows are trusted within their weekly
    /// window; a real user open refreshes them live via the OAuth API.
    ///
    /// The hook is authoritative for both windows even when it reports only one (see
    /// `parseHookRateLimits`): a reported window replaces the cache's, and an omitted one is dropped
    /// rather than carried over. Claude Code omits a window once its `resets_at` has passed, so the
    /// cached copy is exactly the refilled window's stale percent — and `live: true` below skips
    /// reset-classification, so carrying it would show that percent as current. Dropped, the window
    /// reads as 0% used, which after a reset is the truth.
    func claudeCardFromHook(_ hook: (five: (used: Double, reset: Date?)?, seven: (used: Double, reset: Date?)?),
                            cached: [String: Any], plan: String? = nil) -> ServiceStatus {
        var root = cached
        let iso = ISO8601DateFormatter()
        func windowDict(_ w: (used: Double, reset: Date?)) -> [String: Any] {
            var d: [String: Any] = ["utilization": w.used]
            if let r = w.reset { d["resets_at"] = iso.string(from: r) }
            return d
        }
        // A window the account has but the hook left out has reset: it reads as refilled. One the
        // account never had (a Team seat without a weekly limit) stays absent. Ultra loses the
        // five-hour window outright after verification, so there an older cache's copy would come
        // back as a full 100% ghost: its plan keeps the window from being rebuilt.
        let hadFive = LiveUsageDataSource.claudeHasWindow(root, "five_hour")
            && plan?.caseInsensitiveCompare("Ultra") != .orderedSame
        let hadSeven = LiveUsageDataSource.claudeHasWindow(root, "seven_day")
        for k in root.keys where k == "five_hour" || k.hasPrefix("five_hour_")
            || k == "seven_day" || k.hasPrefix("seven_day_") { root.removeValue(forKey: k) }
        if let five = hook.five { root["five_hour"] = windowDict(five) } else if hadFive { root["five_hour"] = ["utilization": 0.0] }
        if let seven = hook.seven { root["seven_day"] = windowDict(seven) } else if hadSeven { root["seven_day"] = ["utilization": 0.0] }
        return buildClaudeStatus(from: root, note: "statusline hook", live: true)
    }

    /// The OAuth token from the on-disk credential file only (no keychain, so no prompt).
    private func readClaudeCredentialFileToken() -> ClaudeToken? {
        let credPath = URL(fileURLWithPath: MimirStatusLineHook.claudePath(".credentials.json"))
        guard let data = try? Data(contentsOf: credPath),
              let raw = String(data: data, encoding: .utf8) else { return nil }
        return parseClaudeToken(raw)
    }

    /// When this process started. A cache entry older than this was written by a previous run —
    /// see `claudeCacheCountsAsFresh`.
    private static let launchedAt = Date()

    /// Is a cache entry fresh enough to skip a live fetch?
    ///
    /// Age alone isn't the whole rule. An entry written by an *earlier* run still loads instantly
    /// (that's what keeps the card from flashing placeholders at launch), but it must never let the
    /// app skip its first refresh: right after an update the user would otherwise stare at the
    /// previous version's numbers until the interval lapsed. `writtenThisSession` marks the callers
    /// that decide whether to fetch; the deep fallbacks pass false and keep trusting age alone.
    ///
    /// Pure so the rule can be unit-tested without touching the filesystem.
    static func claudeCacheCountsAsFresh(
        modifiedAt: Date, now: Date, maxAge: TimeInterval,
        launchedAt: Date, writtenThisSession: Bool
    ) -> Bool {
        guard now.timeIntervalSince(modifiedAt) <= maxAge else { return false }
        return writtenThisSession ? modifiedAt >= launchedAt : true
    }

    private func readClaudeUsageCache(maxAge: TimeInterval, writtenThisSession: Bool = false) -> [String: Any]? {
        let url = claudeUsageCacheURL()
        guard let values = try? url.resourceValues(forKeys: [.contentModificationDateKey]),
              let modifiedAt = values.contentModificationDate,
              Self.claudeCacheCountsAsFresh(modifiedAt: modifiedAt, now: Date(), maxAge: maxAge,
                                            launchedAt: Self.launchedAt,
                                            writtenThisSession: writtenThisSession) else {
            return nil
        }
        return readClaudeUsageCacheRaw()
    }

    /// Drop the cached usage and the saved snapshot when the account that produced them is not the
    /// one we just read. Without this the previous account's percentages survive the switch: the
    /// 5-minute cache shows them until it ages out, and the snapshot can show them for up to a day
    /// whenever a live fetch fails.
    ///
    /// The id is the organization UUID: Claude Code's profile (`.claude.json`) names it, and so does
    /// Claude.app's session, so a switch made through either is caught.
    func noteClaudeAccount(_ accountID: String) {
        let url = claudeAccountFileURL()
        let previous = try? String(contentsOf: url, encoding: .utf8)
        if let previous, previous != accountID {
            try? FileManager.default.removeItem(at: claudeUsageCacheURL())
            try? FileManager.default.removeItem(at: snapshotURL(for: "Claude"))
        }
        if previous != accountID {
            try? FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? accountID.write(to: url, atomically: true, encoding: .utf8)
        }
    }

    private func claudeAccountFileURL() -> URL {
        LiveUsageDataSource.supportDirectory.appendingPathComponent("claude_account")
    }

    /// The cached usage JSON regardless of age — used as a deep fallback that is trusted not by
    /// age but by each window's reset time (a weekly number from a 3-day-old cache is still right
    /// if that week hasn't reset yet).
    private func readClaudeUsageCacheRaw() -> [String: Any]? {
        guard let data = try? Data(contentsOf: claudeUsageCacheURL()),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        return root
    }

    /// Write a usage answer to the cache and return the root to build the card from. An answer that
    /// doesn't carry the reset grants at all (the OAuth endpoint never does — see
    /// `claudeResetGrantRows`) keeps the ones the previous cache knew while any is still unexpired,
    /// so falling back from Claude.app's session to OAuth doesn't wipe them. The cache is dropped on
    /// an account switch (`noteClaudeAccount`), so they never cross accounts.
    @discardableResult
    func writeClaudeUsageCache(_ data: Data, to url: URL? = nil, now: Date = Date()) -> [String: Any]? {
        guard var root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        let url = url ?? claudeUsageCacheURL()
        var out = data
        if !(root["cedar_ember"] is [String: Any]),
           let old = try? Data(contentsOf: url),
           let previous = try? JSONSerialization.jsonObject(with: old) as? [String: Any],
           let cedar = previous["cedar_ember"] as? [String: Any],
           (cedar["grants"] as? [[String: Any]] ?? []).contains(where: {
               (($0["ends_at"] as? String).flatMap(parseISO8601) ?? .distantPast) > now
           }) {
            root["cedar_ember"] = cedar
            out = (try? JSONSerialization.data(withJSONObject: root)) ?? data
        }
        do {
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try out.write(to: url, options: .atomic)
        } catch {
            // Cache is an optimization; the live result is still usable.
        }
        return root
    }

    private func claudeUsageCacheURL() -> URL {
        LiveUsageDataSource.supportDirectory.appendingPathComponent("claude_usage.json")
    }

    /// nil unless the login holds a usable (non-blank) access token: an entry carrying only an MCP
    /// login, or an emptied `accessToken`, is no login — so the next source gets its turn instead of
    /// a blank token winning (and 401ing) ahead of a valid one.
    func parseClaudeToken(_ raw: String) -> ClaudeToken? {
        if raw.hasPrefix("sk-ant-") || raw.hasPrefix("sk-ant-oat") {
            return ClaudeToken(accessToken: raw, expiresAt: nil)
        }
        guard let data = raw.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        func usable(_ token: Any?) -> String? {
            (token as? String).flatMap { $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : $0 }
        }
        if let oauth = obj["claudeAiOauth"] as? [String: Any], let token = usable(oauth["accessToken"]) {
            return ClaudeToken(accessToken: token, expiresAt: epochMillisToDate(oauth["expiresAt"]),
                               renewable: usable(oauth["refreshToken"]) != nil)
        }
        if let token = usable(obj["accessToken"]) {
            return ClaudeToken(accessToken: token, expiresAt: epochMillisToDate(obj["expiresAt"]),
                               renewable: usable(obj["refreshToken"]) != nil)
        }
        return nil
    }
    /// Claude Code no longer keeps its login only under the exact legacy service name — newer
    /// versions write per-config items named "Claude Code-credentials-<hash>" and leave the legacy
    /// item behind with a dead token. List every matching item's ATTRIBUTES (no kSecReturnData, so
    /// this never pops the keychain prompt) and order newest-modified first: the item Claude Code
    /// last rewrote is the live login.
    ///
    /// `excluding` drops the items a second login owns (see `claudeKeychainService(forConfigDir:)`):
    /// newest-first would otherwise hand the main card whichever account refreshed last.
    static func claudeKeychainServicesOrdered(_ items: [(service: String, modifiedAt: Date?)],
                                              excluding: Set<String> = []) -> [String] {
        items.filter { $0.service == claudeKeychainService || $0.service.hasPrefix("\(claudeKeychainService)-") }
            .filter { !excluding.contains($0.service) }
            .sorted { ($0.modifiedAt ?? .distantPast) > ($1.modifiedAt ?? .distantPast) }
            .map(\.service)
    }

    private func claudeKeychainCandidates() -> [(service: String, account: String?, modifiedAt: Date?)] {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecMatchLimit as String: kSecMatchLimitAll,
            kSecReturnAttributes as String: true
        ]
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let items = result as? [[String: Any]] else { return [] }
        let attrs = items.compactMap { dict -> (service: String, account: String?, modifiedAt: Date?)? in
            guard let service = dict[kSecAttrService as String] as? String else { return nil }
            return (service, dict[kSecAttrAccount as String] as? String,
                    dict[kSecAttrModificationDate as String] as? Date)
        }
        let others = Set(ExtraAccount.claude.map { Self.claudeKeychainService(forConfigDir: $0.dir.path) })
        let ordered = Self.claudeKeychainServicesOrdered(attrs.map { ($0.service, $0.modifiedAt) },
                                                         excluding: others)
        return ordered.compactMap { service in
            attrs.first { $0.service == service }
        }
    }

    /// One named item's attributes (no data, so no prompt); a missing item still yields the name.
    private func keychainAttributes(_ service: String) -> (service: String, account: String?, modifiedAt: Date?) {
        var result: CFTypeRef?
        let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                    kSecAttrService as String: service,
                                    kSecMatchLimit as String: kSecMatchLimitOne,
                                    kSecReturnAttributes as String: true]
        let attrs = SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess ? result as? [String: Any] : nil
        return (service, attrs?[kSecAttrAccount as String] as? String, attrs?[kSecAttrModificationDate as String] as? Date)
    }

    /// The item Claude Code keeps a `CLAUDE_CONFIG_DIR` login under: the service name plus the first
    /// 8 hex digits of the dir's SHA-256 (Claude Code's own naming).
    static func claudeKeychainService(forConfigDir dir: String) -> String {
        let hash = SHA256.hash(data: Data(dir.utf8)).map { String(format: "%02x", $0) }.joined()
        return "\(claudeKeychainService)-\(hash.prefix(8))"
    }

    /// Modification date of the keychain item we last attempted an interactive in-process read on.
    /// Skip that fallback while unchanged; `/usr/bin/security` is still tried on every read.
    /// Guarded by `lastKeychainReadLock` against concurrent mutation by parallel account fetches.
    private static let lastKeychainReadLock = NSLock()
    nonisolated(unsafe) private static var lastKeychainReadMdate: [String: Date] = [:]

    /// The first candidate, newest first, whose data holds a usable login. Only the newest may be read
    /// `interactive`ly (the one prompt); every later one is read silently, so an entry holding only an
    /// MCP login or a blank token hands over to the next without ever adding a prompt. Pure over
    /// `read` → unit-testable without the keychain.
    func firstUsableClaudeKeychainItem(
        in candidates: [(service: String, account: String?, modifiedAt: Date?)],
        interactive: Bool,
        read: ((service: String, account: String?, modifiedAt: Date?), Bool) -> String?
    ) -> String? {
        for (i, candidate) in candidates.enumerated() {
            if let value = read(candidate, interactive && i == 0),
               parseClaudeToken(value.trimmingCharacters(in: .whitespacesAndNewlines)) != nil { return value }
        }
        return nil
    }

    /// Read the DATA of the newest-modified Claude Code keychain item that holds a usable login — the
    /// login Claude Code last wrote (on macOS normally the plain "Claude Code-credentials"). Try
    /// `/usr/bin/security` first; if it fails, at most ONE item — the newest — is read in-process with
    /// interaction allowed: one possible prompt, not one per item. Looping
    /// prompting reads over every candidate (24+ stale per-config items on a long-lived machine) fired a
    /// prompt for each until one parsed — a storm — and because each item has its own ACL, the user's
    /// "Always Allow" on one never covered the next. Older items are therefore read only silently
    /// (interaction not allowed): a newest item that holds just an MCP login or a blank token falls
    /// through to the next real login without a single extra prompt.
    /// `service` names a second login's item outright (see `claudeKeychainService(forConfigDir:)`).
    private func readClaudeKeychainItem(interactive: Bool, service: String? = nil) -> String? {
        let candidates = service.map { [keychainAttributes($0)] } ?? claudeKeychainCandidates()
        return firstUsableClaudeKeychainItem(in: candidates, interactive: interactive) {
            readClaudeKeychainData($0, interactive: $1)
        }
    }

    /// One Claude Code item's data: prompt-free `/usr/bin/security` first, then the existing fallback.
    private func readClaudeKeychainData(_ candidate: (service: String, account: String?, modifiedAt: Date?),
                                        interactive: Bool) -> String? {
        var args = ["find-generic-password", "-s", candidate.service]
        if let account = candidate.account { args += ["-a", account] }
        args.append("-w")
        let output = runCommand("/usr/bin/security", args, timeout: 5, requireSuccess: true)
        return Self.claudeKeychainData(securityOutput: output) {
            readClaudeKeychainDataInProcess(candidate, interactive: interactive)
        }
    }

    static func claudeKeychainData(securityOutput: String, fallback: () -> String?) -> String? {
        var value = securityOutput
        while value.last == "\n" || value.last == "\r" { value.removeLast() }
        return value.isEmpty ? fallback() : value
    }

    private func readClaudeKeychainDataInProcess(_ candidate: (service: String, account: String?, modifiedAt: Date?),
                                                 interactive: Bool) -> String? {
        let query: [String: Any] = {
            var q: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: candidate.service,
                kSecReturnData as String: true,
                kSecMatchLimit as String: kSecMatchLimitOne
            ]
            // A background read attaches an interaction-not-allowed context: if Mimir is already in the
            // item's ACL (the user granted once) the read succeeds SILENTLY and keeps the card on live
            // data; if not, it fails with errSecInteractionNotAllowed — never a prompt. Verified: this
            // suppresses the macOS keychain dialog. The prompting (grant) read is reserved for a user
            // action (opening Mimir), so a background tick can never pop the dialog.
            if !interactive {
                let ctx = LAContext()
                ctx.interactionNotAllowed = true
                q[kSecUseAuthenticationContext as String] = ctx
            }
            return q
        }()

        // The mdate gate applies only to the interactive (prompting) read: don't re-pop the dialog for
        // a token we've already tried — only when Claude Code rotates it (its item's mtime advances).
        // Silent reads never prompt, so they're free to run every tick (gated instead by the token
        // caches upstream) and pick up a freshly rotated token the moment it lands.
        if interactive {
            let shouldSkip = Self.lastKeychainReadLock.withLock {
                if let last = Self.lastKeychainReadMdate[candidate.service], let mdate = candidate.modifiedAt, mdate <= last {
                    return true
                }
                Self.lastKeychainReadMdate[candidate.service] = candidate.modifiedAt
                return false
            }
            if shouldSkip { return nil }
        }

        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data,
              let value = String(data: data, encoding: .utf8) else {
            return nil
        }
        return value
    }

    static let mimirClaudeKeychainService = "Mimir-claude-oauth"

    /// Cache ONLY the short-lived access token (+ its expiry) in Mimir's OWN keychain item. We never
    /// store the refresh token here: refresh tokens rotate single-use and are shared with Claude
    /// Code, so refreshing from a private copy would silently invalidate Claude Code's own login.
    /// This item is owned by Mimir, so reading it back never prompts — it lets a background tick
    /// reuse a still-valid access token instead of reaching for Claude Code's keychain item.
    private func cacheMimirClaudeToken(_ token: ClaudeToken, service: String = mimirClaudeKeychainService) {
        guard let expiresAt = token.expiresAt else { return }  // nothing to expiry-check → don't cache
        let payload: [String: Any] = [
            "accessToken": token.accessToken,
            "expiresAt": Int(expiresAt.timeIntervalSince1970 * 1000)
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: payload) else { return }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: NSUserName()
        ]
        if SecItemUpdate(query as CFDictionary, [kSecValueData as String: data] as CFDictionary) == errSecItemNotFound {
            var add = query
            add[kSecValueData as String] = data
            // Background refreshes run while the screen may be locked, so the item must be readable
            // after the first unlock — not only while unlocked (the SecItemAdd default).
            add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
            SecItemAdd(add as CFDictionary, nil)
        }
    }

    /// Drop Mimir's cached access token. Called when the server rejects it (401/403): otherwise a
    /// background tick would keep replaying the dead token instead of trying fresh keychain data.
    /// Safe to call when the item is absent (`SecItemDelete` no-ops).
    private func deleteMimirClaudeToken(service: String = mimirClaudeKeychainService) {
        SecItemDelete([
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service
        ] as CFDictionary)
    }

    /// Read Mimir's own cached access token (prompt-free — Mimir owns this item). Returns nil when
    /// the item is missing or malformed; the caller checks `expiresAt` before trusting it.
    private func readMimirClaudeToken(service: String = mimirClaudeKeychainService) -> ClaudeToken? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data,
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let access = obj["accessToken"] as? String, !access.isEmpty else {
            return nil
        }
        return ClaudeToken(accessToken: access, expiresAt: epochMillisToDate(obj["expiresAt"]))
    }
}
