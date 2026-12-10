import Foundation

extension LiveUsageDataSource {
    func fetchAntigravity() async -> ServiceStatus {
        let defaults = ["Gemini", "Claude"]
        let snapshot = fetchAntigravitySnapshot()
        // Only the IDE's language server names the login; the CLI and Cockpit don't. Their cards keep
        // the plan and e-mail the last IDE reading saved, instead of losing them whenever the IDE closes.
        let known = snapshot?.account
        // Primary live source: the grouped weekly + 5h quota summary that backs the IDE's
        // "Model Quota" page. Antigravity moved quota off per-model and onto shared group
        // buckets (Gemini / Claude), each with a weekly and a 5-hour window.
        if let summary = fetchAntigravityQuotaSummary()?.withAccount(known) {
            let complete = completeAntigravityWindows(summary, hook: readAntigravityHookUsage())
            saveAntigravitySnapshot(complete)
            return complete
        }
        // The interactive CLI already fetched these quotas. Prefer its fresh statusLine capture
        // to starting another agy process, while keeping the IDE's richer summary primary.
        if let hook = readAntigravityHookUsage()?.withAccount(known) {
            let complete = completeAntigravityWindows(hook)
            saveAntigravitySnapshot(complete)
            return complete
        }
        // No IDE running? The CLI carries the same numbers. `agy` users have no language server
        // process, no CSRF token and no Cockpit directory, so every source around this one misses
        // them entirely and their card never appears.
        if let cli = fetchAntigravityCLI()?.withAccount(known) {
            let complete = completeAntigravityWindows(cli)
            saveAntigravitySnapshot(complete)
            return complete
        }
        if let authorized = await fetchAntigravityAuthorized(models: defaults)?.withAccount(known) {
            let complete = completeAntigravityWindows(authorized)
            saveAntigravitySnapshot(complete)
            return complete
        }
        if let cached = fetchAntigravityCockpitCache(models: defaults) {
            return completeAntigravityWindows(cached.withAccount(known))
        }
        if let local = fetchAntigravityLocalLanguageServer(models: defaults)?.withAccount(known) {
            let complete = completeAntigravityWindows(local)
            saveAntigravitySnapshot(complete)
            return complete
        }
        // Live sources gone (IDE/Cockpit closed). Fall back to the last snapshot we
        // captured while one was open — valid until its reset time passes.
        if let snapshot {
            return snapshot   // the IDE being closed is normal, not a failed fetch
        }

        let hasAccount = readAntigravityCockpitAccount() != nil
        let note = !hasAccount
            ? String(localized: "open Antigravity or Cockpit")
            : "antigravity auth failed"
        return unavailableService(name: "Antigravity", iconName: "antigravity", models: defaults, note: note)
            .withFetchFailure(hasAccount ? .unavailable : nil)
    }

    /// Keep a live source's rows authoritative, filling only absent family/window pairs.
    /// Read raw snapshot resets: loadSnapshot rolls expired rows forward as estimates.
    /// The snapshot only fills families a live source still reports: a family Google dropped
    /// (Argon, 2026-11) would otherwise be re-saved from itself until its reset passes.
    func completeAntigravityWindows(_ live: ServiceStatus, hook: ServiceStatus? = nil,
                                    snapshotRows: [ModelStatus]? = nil, now: Date = Date()) -> ServiceStatus {
        var models = live.models
        let saved = snapshotRows ?? readAntigravitySnapshotWindows(now: now)
        for row in hook?.models ?? [] {
            guard let window = row.window,
                  !models.contains(where: { $0.name == row.name && $0.window == window }) else { continue }
            models.append(row)
        }
        let families = Set(models.map(\.name))
        for row in saved {
            guard let window = row.window, families.contains(row.name),
                  !models.contains(where: { $0.name == row.name && $0.window == window }),
                  row.resetAt.map({ $0 > now }) ?? false else { continue }
            models.append(row)
        }
        guard models.count != live.models.count else { return live }
        return ServiceStatus(name: live.name, iconName: live.iconName,
                             sessionResetAt: models.compactMap(\.resetAt).min(), weeklyResetAt: live.weeklyResetAt,
                             models: models, isAvailable: live.isAvailable, statusNote: live.statusNote,
                             account: live.account)
    }

    private func readAntigravitySnapshotWindows(now: Date) -> [ModelStatus] {
        guard let data = try? Data(contentsOf: snapshotURL(for: "Antigravity")),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let saved = (root["savedAt"] as? String).flatMap({ parseISO8601($0) }),
              now.timeIntervalSince(saved) <= 30 * 24 * 3_600,
              let rows = root["models"] as? [[String: Any]] else { return [] }
        return rows.compactMap { row in
            guard let name = row["name"] as? String,
                  let percent = row["remainingPercent"] as? Int,
                  let reset = (row["resetAt"] as? String).flatMap({ parseISO8601($0) }), reset > now,
                  let windowRaw = row["window"] as? String else { return nil }
            let window: ModelWindow
            switch windowRaw {
            case "session": window = .session
            case "weekly": window = .weekly
            default: return nil
            }
            return ModelStatus(name: name, remainingPercent: percent, resetAt: reset, window: window)
        }
    }
    /// Prompt-free statusLine input, fresh for 30 minutes like Claude's hook. The map/field names
    /// come from https://antigravity.google/docs/cli/statusline/; bucket-to-family mappings come
    /// from the existing /usage fixtures (3p is the shared Claude/GPT group; Argon and Carbon are in
    /// Gemini's since 2026-11). Unknown IDs and absent fractions are omitted,
    /// never turned into an exhausted window or guessed from the time left until reset.
    func readAntigravityHookUsage(maxAge: TimeInterval = 30 * 60,
                                 path: String = AntigravityStatusLineHook().usageURL.path,
                                 now: Date = Date()) -> ServiceStatus? {
        let url = URL(fileURLWithPath: path)
        guard let values = try? url.resourceValues(forKeys: [.contentModificationDateKey]),
              let captured = values.contentModificationDate,
              now.timeIntervalSince(captured) >= 0, now.timeIntervalSince(captured) <= maxAge,
              let data = try? Data(contentsOf: url),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let quota = root["quota"] as? [String: Any] else { return nil }

        func number(_ raw: Any?) -> Double? {
            if let value = raw as? NSNumber, CFGetTypeID(value) == CFBooleanGetTypeID() { return nil }
            guard let value = doubleValue(raw), value.isFinite else { return nil }
            return value
        }

        let families = [("Gemini", ["gemini"]), ("Claude", ["3p", "claude"])]
        let windows = [("5h", ["5h", "five-hour"]), ("weekly", ["weekly", "7d", "seven-day"])]
        var groups: [[String: Any]] = []
        for (family, prefixes) in families {
            var buckets: [[String: Any]] = []
            for (window, suffixes) in windows {
                var candidates: [(fraction: Double, reset: Date?)] = []
                for prefix in prefixes {
                    for suffix in suffixes {
                        guard let bucket = quota["\(prefix)-\(suffix)"] as? [String: Any],
                              bucket["disabled"] as? Bool != true,
                              let fraction = number(bucket["remaining_fraction"]) else { continue }
                        let stamp = (bucket["reset_time"] as? String).flatMap { parseISO8601($0) }
                        // An unused window reports protobuf's unset Timestamp (1970) and 0 seconds: no
                        // reset, not a lapsed one that would drop the family.
                        let unset = stamp.map { $0.timeIntervalSince1970 <= 0 } ?? false
                        let absolute = unset ? nil : stamp
                        // Relative resets belong to the capture time, not each later poll.
                        let relative = unset ? nil : number(bucket["reset_in_seconds"]).flatMap {
                            $0 >= 0 ? captured.addingTimeInterval($0) : nil
                        }
                        let reset = absolute ?? relative
                        guard reset == nil || reset! > now else { continue }
                        candidates.append((fraction, reset))
                    }
                }
                // Aliases for the same family/window must not produce duplicate rows.
                guard let best = candidates.min(by: { $0.fraction < $1.fraction }) else { continue }
                var bucket: [String: Any] = ["id": window, "remaining_fraction": best.fraction]
                if let reset = best.reset { bucket["reset_time"] = ISO8601DateFormatter().string(from: reset) }
                buckets.append(bucket)
            }
            groups.append(["name": family, "buckets": buckets])
        }
        let models = antigravityQuotaSummaryRows(groups: groups)
        guard !models.isEmpty else { return nil }
        return ServiceStatus(name: "Antigravity", iconName: "antigravity",
                             sessionResetAt: models.compactMap(\.resetAt).min(), weeklyResetAt: nil,
                             models: models, isAvailable: true, statusNote: "antigravity cli")
    }

    /// Antigravity's own CLI: `agy -p /usage` prints the same grouped buckets the IDE's quota page
    /// shows. It authenticates with the token it holds in-process, so unlike every other source here
    /// there is no CSRF token to scrape, no Cockpit directory to read and no credential for Mimir to
    /// hold — the command answers and exits.
    ///
    /// It costs a process spawn and a second or two, so it sits behind the IDE's local gRPC source
    /// (free when the IDE is open) and is throttled: these buckets move on 5-hour and weekly clocks,
    /// so asking more than once every few minutes only burns battery. Between runs the chain falls
    /// through to the snapshot this saved, which is exactly what the snapshot is for.
    private func fetchAntigravityCLI() -> ServiceStatus? {
        let now = Date()
        // Throttle failures too: a machine with no `agy` installed would otherwise spawn a login
        // shell on every refresh tick forever, to learn "still not installed".
        guard now.timeIntervalSince(Self.antigravityCLILastRun)
                >= Self.antigravityCLIInterval(sinceLaunch: now.timeIntervalSince(Self.antigravityCLIStart)) else { return nil }
        Self.antigravityCLILastRun = now

        // An expired token that `agy` can't refresh sends it into interactive OAuth, which opens the
        // browser on the user's login screen. Right after boot the network isn't up yet, so only run
        // it once Google's token endpoint answers. Every run would otherwise also start agy's
        // self-updater (~2 GB a month at this cadence); it honours only a lowercase `true`.
        let noBrowser = Self.agyNoBrowserDir.map { "PATH='\($0)':\"$PATH\" " } ?? ""
        // Gemini.app installs agy here even when the login shell's PATH doesn't include it.
        let out = runShell("export PATH=\"$PATH:$HOME/.gemini/bin\" && command -v agy >/dev/null 2>&1 && curl -s -o /dev/null -m 5 https://oauth2.googleapis.com && exec /usr/bin/env \(noBrowser)AGY_CLI_DISABLE_AUTO_UPDATE=true agy -p /usage --output-format json --print-timeout 30s", timeout: 45)
        guard let data = out.data(using: .utf8),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              root["status"] as? String == "SUCCESS",
              let command = root["command"] as? [String: Any],
              command["name"] as? String == "usage",
              let payload = command["data"] as? [String: Any],
              let groups = payload["groups"] as? [[String: Any]] else {
            return nil
        }

        let models = antigravityQuotaSummaryRows(groups: groups)
        guard !models.isEmpty else { return nil }
        return ServiceStatus(
            name: "Antigravity",
            iconName: "antigravity",
            sessionResetAt: models.compactMap(\.resetAt).min(),
            weeklyResetAt: nil,
            models: models,
            isAvailable: true,
            statusNote: "antigravity cli"
        )
    }

    /// Written and read only from the Antigravity fetch, which the store runs one at a time.
    nonisolated(unsafe) private static var antigravityCLILastRun = Date.distantPast
    /// Set on the first fetch, which runs at launch.
    private static let antigravityCLIStart = Date()

    /// Right after boot the network is often not up yet and the first run fails: try every minute for
    /// the first five, so a day-old snapshot doesn't sit as "couldn't fetch" for five minutes, then
    /// every five. A little under a minute, so the 60-second poll's jitter never skips a turn.
    static func antigravityCLIInterval(sinceLaunch: TimeInterval) -> TimeInterval {
        sinceLaunch < 5 * 60 ? 50 : 5 * 60
    }

    /// A directory whose `open` and `xdg-open` only fail. Whenever its silent login hiccups (no
    /// network yet, a keychain timeout after wake) `agy -p` falls back to browser sign-in, started
    /// through `open` on PATH; first on agy's PATH, this keeps the browser shut. agy has no switch for it.
    private static let agyNoBrowserDir: String? = {
        let dir = supportDirectory.appendingPathComponent("agy-no-browser")
        do {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            for name in ["open", "xdg-open"] {
                let stub = dir.appendingPathComponent(name)
                try "#!/bin/sh\nexit 1\n".write(to: stub, atomically: true, encoding: .utf8)
                try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: stub.path)
            }
            return dir.path
        } catch {
            return nil
        }
    }()

    private func fetchAntigravityAuthorized(models defaults: [String]) async -> ServiceStatus? {
        guard let account = readAntigravityCockpitAccount(),
              let token = await antigravityAccessToken(from: account) else {
            return nil
        }

        let projectID = account["projectId"] as? String
        let isGcpTos = account["isGcpTos"] as? Bool ?? false
        let baseURL = isGcpTos ? "https://cloudcode-pa.googleapis.com" : "https://daily-cloudcode-pa.googleapis.com"
        var req = URLRequest(url: URL(string: "\(baseURL)/v1internal:fetchAvailableModels")!, timeoutInterval: 10)
        req.httpMethod = "POST"
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("antigravity/unknown darwin/arm64", forHTTPHeaderField: "User-Agent")
        let bodyObj: [String: Any] = projectID.map { ["project": $0] } ?? [:]
        req.httpBody = try? JSONSerialization.data(withJSONObject: bodyObj)

        do {
            let (data, response) = try await URLSession.shared.data(for: req)
            guard (response as? HTTPURLResponse).map({ 200 ... 299 ~= $0.statusCode }) == true,
                  let root = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                return nil
            }
            let normalized = normalizeAntigravityModels(root)
            guard normalized.contains(where: { $0.resetAt != nil }) else { return nil }
            return ServiceStatus(
                name: "Antigravity",
                iconName: "antigravity",
                sessionResetAt: normalized.compactMap(\.resetAt).sorted().first,
                weeklyResetAt: nil,
                models: normalized,
                isAvailable: true,
                statusNote: "cloudcode authorized"
            )
        } catch {
            return nil
        }
    }

    private func fetchAntigravityCockpitCache(models defaults: [String]) -> ServiceStatus? {
        let cacheRoot = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".antigravity_cockpit/cache/quota_api_v1_plugin/authorized")
        guard let file = latestFile(in: cacheRoot, pathExtension: "json"),
              let attrs = try? FileManager.default.attributesOfItem(atPath: file.path),
              let modDate = attrs[.modificationDate] as? Date,
              Date().timeIntervalSince(modDate) < 6 * 3_600,
              let data = try? Data(contentsOf: file),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }

        let normalized = normalizeAntigravityModels(root)
        guard normalized.contains(where: { $0.resetAt != nil }) else { return nil }
        return ServiceStatus(
            name: "Antigravity",
            iconName: "antigravity",
            sessionResetAt: normalized.compactMap(\.resetAt).sorted().first,
            weeklyResetAt: nil,
            models: normalized,
            isAvailable: true,
            statusNote: "cockpit cache"
        )
    }

    /// Locate the running Antigravity language server and return its CSRF token plus the
    /// localhost ports it listens on. Shared by every local-gRPC fetch so the process /
    /// port discovery (and its lsof gotcha) lives in one place.
    private func antigravityLanguageServerEndpoints() -> [(csrf: String, ports: [Int])] {
        runShell("ps -ax -o pid=,command= | grep 'bin/language_server' | grep antigravity | grep -v grep")
            .split(separator: "\n")
            .compactMap { row in
                let command = String(row)
                guard let pidStr = command.split(separator: " ").first.map(String.init),
                      let pidInt = Int(pidStr),
                      let csrf = extractFlag("--csrf_token", from: command) else {
                    return nil
                }

                // -a ANDs the filters; without it lsof ORs -iTCP and -p, returning every
                // listening port on the system and forcing dozens of curl probes that blow the timeout.
                let ports = runShell("lsof -a -nP -iTCP -sTCP:LISTEN -p \(pidInt) | awk '{print $9}' | sed -E 's/.*:([0-9]+)->?.*/\\1/' | sed -E 's/.*:([0-9]+)$/\\1/' | sort -u")
                    .split(separator: "\n")
                    .compactMap { Int($0) }
                return ports.isEmpty ? nil : (csrf, ports)
            }
    }

    /// Ask every running language server, on each of its ports, until one returns a response
    /// `accept` recognises. Returns the payload plus the endpoint it came from, since the credit
    /// row is fetched from that same server.
    ///
    /// Several servers can run at once — Antigravity.app and Antigravity IDE.app both ship one and
    /// report the *same* account quota — and a freshly started one answers
    /// `"error getting token source"` while its sibling is serving fine. Trying only the first
    /// process would drop the whole live source while a working server sat right next to it.
    private func antigravityProbe(path: String,
                                  accept: ([String: Any]) -> Bool) -> (json: [String: Any], csrf: String, ports: [Int])? {
        let body = "{\"metadata\":{\"ideName\":\"antigravity\",\"extensionName\":\"antigravity\",\"locale\":\"en\",\"ideVersion\":\"unknown\"}}"
        for (csrf, ports) in antigravityLanguageServerEndpoints() {
            for p in ports {
                let out = antigravityCurl(port: p, path: path, body: body, csrf: csrf)
                guard let data = out.data(using: .utf8),
                      let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                      accept(json) else { continue }
                return (json, csrf, ports)
            }
        }
        return nil
    }

    /// Call the grouped quota summary RPC the IDE's Model Quota page uses. Each group
    /// (Gemini, Claude) carries a weekly and a 5-hour bucket — flattened to one row each.
    private func fetchAntigravityQuotaSummary() -> ServiceStatus? {
        guard let hit = antigravityProbe(path: "RetrieveUserQuotaSummary", accept: { json in
            let g = (json["response"] as? [String: Any])?["groups"] as? [[String: Any]]
            return !(g?.isEmpty ?? true)
        }) else {
            return nil
        }
        let (csrf, ports) = (hit.csrf, hit.ports)
        guard let response = hit.json["response"] as? [String: Any],
              let groups = response["groups"] as? [[String: Any]] else {
            return nil
        }

        var models = antigravityQuotaSummaryRows(groups: groups)
        guard !models.isEmpty else {
            return nil
        }
        let userStatus = antigravityUserStatus(csrf: csrf, ports: ports)
        if let credit = userStatus.flatMap(antigravityCreditRow) {
            models.append(credit)
        }
        return ServiceStatus(
            name: "Antigravity",
            iconName: "antigravity",
            sessionResetAt: models.compactMap(\.resetAt).min(),
            weeklyResetAt: nil,
            models: models,
            isAvailable: true,
            statusNote: "quota summary",
            account: userStatus.flatMap(Self.antigravityAccount)
        )
    }

    /// The signed-in user's `GetUserStatus` from the first port that answers it.
    private func antigravityUserStatus(csrf: String, ports: [Int]) -> [String: Any]? {
        let body = "{\"metadata\":{\"ideName\":\"antigravity\",\"locale\":\"en\"}}"
        for p in ports {
            let out = antigravityCurl(port: p, path: "GetUserStatus", body: body, csrf: csrf)
            if let data = out.data(using: .utf8),
               let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let userStatus = json["userStatus"] as? [String: Any] {
                return userStatus
            }
        }
        return nil
    }

    /// The login and plan from `GetUserStatus`: `userTier.name` ("Google AI Pro") and `email`.
    static func antigravityAccount(_ userStatus: [String: Any]) -> AccountInfo? {
        let email = userStatus["email"] as? String
        let plan = AccountInfo.antigravityPlan((userStatus["userTier"] as? [String: Any])?["name"] as? String)
        guard email != nil || plan != nil else { return nil }
        return AccountInfo(plan: plan, email: email, id: email)
    }

    /// Google One AI credit balance from Antigravity's GetUserStatus (`userTier.availableCredits`),
    /// shown alongside the quota rows. `creditAmount`/`minimumCreditAmountForUsage` are JSON strings.
    private func antigravityCreditRow(_ userStatus: [String: Any]) -> ModelStatus? {
        func num(_ raw: Any?) -> Double? { (raw as? String).flatMap(Double.init) ?? doubleValue(raw) }
        guard let tier = userStatus["userTier"] as? [String: Any],
              let credits = tier["availableCredits"] as? [[String: Any]], !credits.isEmpty else { return nil }
        let one = credits.first { ($0["creditType"] as? String)?.contains("GOOGLE_ONE") == true } ?? credits[0]
        guard let amount = num(one["creditAmount"]) else { return nil }
        let minimum = num(one["minimumCreditAmountForUsage"]) ?? 0
        return ModelStatus(name: antigravityCreditLabel(one["creditType"] as? String),
                           remainingPercent: 0, resetAt: nil,
                           valueText: String(Int(amount)), isLow: amount < minimum, symbol: "dollarsign.circle")
    }

    /// Label for the credit row. Google One is the only type seen in the wild, so it gets the
    /// designed "AI credit" name; anything else is titled from the raw type (GEMINI_ULTRA →
    /// "Gemini Ultra") rather than being mislabelled as Google One.
    func antigravityCreditLabel(_ creditType: String?) -> String {
        guard let creditType, !creditType.isEmpty, !creditType.contains("GOOGLE_ONE") else {
            return String(localized: "AI credit")
        }
        return creditType
            .split(whereSeparator: { $0 == "_" || $0 == "-" })
            .map(\.capitalized)
            .joined(separator: " ")
    }

    /// Flatten `groups[].buckets[]` into one row per (group × window), ordered 5h then
    /// weekly within each group: Gemini · 5h, Gemini · Weekly, Claude · 5h, Claude · Weekly.
    func antigravityQuotaSummaryRows(groups: [[String: Any]]) -> [ModelStatus] {
        var rows: [ModelStatus] = []
        for group in groups {
            // The gRPC response is camelCase, the CLI's JSON snake_case, and the group's label is
            // `displayName` in one and `name` in the other. Reading both spellings here keeps one
            // row builder for both sources instead of a near-copy that drifts.
            let label = (group["displayName"] as? String) ?? (group["name"] as? String) ?? ""
            let family = antigravityFamilyLabel(label)
            let buckets = (group["buckets"] as? [[String: Any]] ?? [])
                .sorted { !antigravityBucketIsWeekly($0) && antigravityBucketIsWeekly($1) }
            for bucket in buckets {
                let fraction = doubleValue(bucket["remainingFraction"])
                    ?? doubleValue(bucket["remaining_fraction"])
                let reset = ((bucket["resetTime"] as? String) ?? (bucket["reset_time"] as? String))
                    .flatMap { parseISO8601($0) }
                    // An unused window reports protobuf's unset Timestamp (1970-01-01): no reset, not a lapsed one.
                    .flatMap { $0.timeIntervalSince1970 > 0 ? $0 : nil }
                let id = (bucket["bucketId"] as? String) ?? (bucket["id"] as? String) ?? ""
                // Google omits the fraction at zero; require a window before treating it as exhausted.
                guard fraction != nil || reset != nil || !id.isEmpty else { continue }
                let percent = Int((min(1, max(0, fraction ?? 0)) * 100).rounded())
                let window: ModelWindow = antigravityBucketIsWeekly(bucket) ? .weekly : .session
                rows.append(ModelStatus(name: family, remainingPercent: percent, resetAt: reset, window: window))
            }
        }
        return rows
    }

    /// Which window a bucket belongs to. Classified from the bucket's own id/name FIRST — several
    /// independent competitor implementations (reading real `RetrieveUserQuotaSummary` responses)
    /// agree the flat `window` field this used to rely on is either absent or unreliable, with the
    /// window instead baked into an id like "gemini-5h"/"gemini-weekly"/"3p-5h"/"3p-weekly". Getting
    /// this wrong isn't cosmetic: `ServiceStatus.families(in:)` (MimirModels.swift) keys its 5h/weekly
    /// readings by `ModelWindow`, so every bucket misread as `.session` makes the weekly one silently
    /// overwrite the 5h one (or vice versa) with no error — the weekly row just never appears. `window`
    /// is kept as a last-resort fallback for any account that still reports it.
    private func antigravityBucketIsWeekly(_ bucket: [String: Any]) -> Bool {
        let id = ((bucket["bucketId"] as? String) ?? (bucket["id"] as? String)
            ?? (bucket["displayName"] as? String) ?? (bucket["name"] as? String) ?? "").lowercased()
        if id.contains("weekly") || id.contains("7d") { return true }
        if id.contains("5h") || id.contains("session") || id.contains("hour") { return false }
        let window = (bucket["window"] as? String)?.lowercased() ?? ""
        return window.contains("weekly") || window.contains("7d") || window.contains("seven-day")
    }

    private func antigravityFamilyLabel(_ displayName: String) -> String {
        let lower = displayName.lowercased()
        // Only the shared group is "Gemini": a model with a weekly of its own keeps its name, or its
        // 0% weekly overwrites the shared one in the family merge.
        if lower.replacingOccurrences(of: "models", with: "").trimmingCharacters(in: .whitespaces) == "gemini" {
            return "Gemini"
        }
        if lower.contains("claude") || lower.contains("gpt") { return "Claude" }
        return displayName.isEmpty ? "Antigravity" : displayName
    }

    private func fetchAntigravityLocalLanguageServer(models defaults: [String]) -> ServiceStatus? {
        guard let payload = antigravityProbe(path: "GetUserStatus",
                                             accept: { $0["userStatus"] != nil })?.json else {
            return nil
        }

        let normalized = normalizeAntigravityModels(payload)
        guard !normalized.isEmpty else { return nil }
        return ServiceStatus(
            name: "Antigravity",
            iconName: "antigravity",
            sessionResetAt: normalized.compactMap(\.resetAt).sorted().first,
            weeklyResetAt: nil,
            models: normalized,
            isAvailable: true,
            statusNote: "local language server",
            account: (payload["userStatus"] as? [String: Any]).flatMap(Self.antigravityAccount)
        )
    }

    func normalizeAntigravityModels(_ root: [String: Any]) -> [ModelStatus] {
        let configs = antigravityModelConfigs(from: root)
        guard !configs.isEmpty else { return [] }

        var gemini: [ModelStatus] = []
        var claude: [ModelStatus] = []

        for c in configs {
            guard let quota = c["quotaInfo"] as? [String: Any] else { continue }
            let rawName = [
                c["_key"] as? String,
                c["displayName"] as? String,
                c["displayLabel"] as? String,
                c["label"] as? String,
                c["model"] as? String,
                c["modelId"] as? String,
                (c["modelOrAlias"] as? [String: Any])?["model"] as? String
            ]
                .compactMap { $0 }
                .joined(separator: " ")
                .lowercased()
            let remaining = doubleValue(quota["remainingFraction"]) ?? 0
            let remainingPercent = Int(min(100, max(0, remaining * 100)).rounded())
            let reset = (quota["resetTime"] as? String).flatMap { parseISO8601($0) }.map { projectAntigravityReset($0) }
            let status = ModelStatus(name: "", remainingPercent: max(0, min(100, remainingPercent)), resetAt: reset)

            if rawName.contains("gemini") {
                gemini.append(status)
            } else if rawName.contains("claude") || rawName.contains("gpt-oss") || rawName.contains("model_openai_gpt_oss") {
                claude.append(status)
            }
        }

        // A family with no quota in the answer gets no row: Google stopped sending Gemini's here, and
        // some plans lose every Claude model on 2 November — a made-up 0% would read as "used up".
        return [
            pickModel("Gemini", from: gemini),
            pickModel("Claude", from: claude)
        ].compactMap { $0 }
    }


    private func antigravityModelConfigs(from root: [String: Any]) -> [[String: Any]] {
        if let payload = root["payload"] as? [String: Any] {
            return antigravityModelConfigs(from: payload)
        }
        if let models = root["models"] as? [String: Any] {
            return models.compactMap { key, value in
                guard var model = value as? [String: Any] else { return nil }
                model["_key"] = key
                return model
            }
        }
        if let userStatus = root["userStatus"] as? [String: Any],
           let cascade = userStatus["cascadeModelConfigData"] as? [String: Any],
           let configs = cascade["clientModelConfigs"] as? [[String: Any]] {
            return configs
        }
        return []
    }

    private func projectAntigravityReset(_ date: Date) -> Date {
        guard date < Date() else { return date }
        let period: TimeInterval = 5 * 3_600
        let elapsed = Date().timeIntervalSince(date)
        return date.addingTimeInterval(ceil(elapsed / period) * period)
    }

    private func pickModel(_ name: String, from candidates: [ModelStatus]) -> ModelStatus? {
        guard let best = candidates.sorted(by: { lhs, rhs in
            if lhs.remainingPercent != rhs.remainingPercent {
                return lhs.remainingPercent < rhs.remainingPercent
            }
            switch (lhs.resetAt, rhs.resetAt) {
            case let (l?, r?):
                return l < r
            case (_?, nil):
                return true
            case (nil, _?):
                return false
            case (nil, nil):
                return false
            }
        }).first else {
            return nil
        }
        return ModelStatus(name: name, remainingPercent: best.remainingPercent, resetAt: best.resetAt, window: .session)
    }
    private func readAntigravityCockpitAccount() -> [String: Any]? {
        let path = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".antigravity_cockpit/credentials.json")
        guard let data = try? Data(contentsOf: path),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let accounts = root["accounts"] as? [String: Any] else {
            return nil
        }

        return accounts.values.compactMap { $0 as? [String: Any] }.first {
            ($0["refreshToken"] as? String)?.isEmpty == false || ($0["accessToken"] as? String)?.isEmpty == false
        }
    }

    private func antigravityAccessToken(from account: [String: Any]) async -> String? {
        if let accessToken = account["accessToken"] as? String, !accessToken.isEmpty,
           let expiresRaw = account["expiresAt"] as? String,
           let expiresAt = parseISO8601(expiresRaw),
           expiresAt.timeIntervalSinceNow > 300 {
            return accessToken
        }

        guard let refreshToken = account["refreshToken"] as? String, !refreshToken.isEmpty else {
            return account["accessToken"] as? String
        }

        var req = URLRequest(url: URL(string: "https://oauth2.googleapis.com/token")!, timeoutInterval: 10)
        req.httpMethod = "POST"
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        // client_id ve client_secret Antigravity Cockpit kurulumundan okunmalı
        guard let clientId = account["clientId"] as? String, !clientId.isEmpty,
              let clientSecret = account["clientSecret"] as? String, !clientSecret.isEmpty else {
            return nil
        }
        let body = [
            "client_id": clientId,
            "client_secret": clientSecret,
            "refresh_token": refreshToken,
            "grant_type": "refresh_token"
        ]
            .map { "\($0.key)=\(urlEncode($0.value))" }
            .joined(separator: "&")
        req.httpBody = body.data(using: .utf8)

        do {
            let (data, response) = try await URLSession.shared.data(for: req)
            guard (response as? HTTPURLResponse).map({ 200 ... 299 ~= $0.statusCode }) == true,
                  let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let accessToken = root["access_token"] as? String,
                  !accessToken.isEmpty else {
                return account["accessToken"] as? String
            }
            return accessToken
        } catch {
            return account["accessToken"] as? String
        }
    }
    /// POSTs to a local Antigravity language-server endpoint. The CSRF token is fed
    /// through curl's stdin config (`--config -`) instead of a `-H` argument, so it
    /// never lands in the process table — unlike command-line arguments, stdin is
    /// not world-readable.
    func antigravityCurl(port p: Int, path: String, body: String, csrf: String) -> String {
        runCommand("/usr/bin/curl", [
            "-ks", "--max-time", "2",
            "--config", "-",
            "-H", "Connect-Protocol-Version: 1",
            "-H", "Content-Type: application/json",
            "--data", body,
            "https://127.0.0.1:\(p)/exa.language_server_pb.LanguageServerService/\(path)"
        ], stdin: "header = \"X-Codeium-Csrf-Token: \(csrf)\"\n")
    }
}
