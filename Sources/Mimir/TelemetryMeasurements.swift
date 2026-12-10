import Foundation

extension Telemetry {
    static func releaseChannel(version: String, betaEnabled: Bool, local: Bool) -> String {
        if local { return "internal" }
        let beta = version.range(of: #"-beta(\.[0-9]+)?$"#, options: .regularExpression) != nil
        return beta || betaEnabled ? "beta" : "stable"
    }

    static func activeProviderNames(from services: [ServiceStatus]) -> [String] {
        Set(services.filter { $0.isAvailable || $0.isStale }.compactMap { serviceName($0.iconName) }).sorted()
    }

    static func serviceName(_ iconName: String) -> String? {
        switch iconName {
        case "claude", "codex", "antigravity": iconName
        default: nil
        }
    }

    static func firstDetections(_ names: [String], defaults: UserDefaults) -> [String] {
        let key = "telemetry.seenProviders"
        let seen = Set(defaults.stringArray(forKey: key) ?? [])
        let new = Set(names.compactMap(serviceName)).subtracting(seen)
        if !new.isEmpty { defaults.set(seen.union(new).sorted(), forKey: key) }
        return new.sorted()
    }

    /// The `quota_fetch_failed` events one refresh should send: a service's reason only when it differs
    /// from the last one sent for that service, so a lasting failure is not reported on every 60-second
    /// poll. A refresh in which none of the service's fetched cards failed clears it. Cards served from
    /// the snapshot during a cooldown (`skipped`) were not fetched and change nothing.
    static func fetchFailuresToReport(_ services: [ServiceStatus], skipped: Set<String>,
                                      lastSent: inout [String: QuotaFetchFailure]) -> [String: QuotaFetchFailure] {
        let fetched = services.filter { !skipped.contains($0.name) }
        var report: [String: QuotaFetchFailure] = [:]
        for service in Set(fetched.compactMap { serviceName($0.iconName) }) {
            let reason = fetched.first { serviceName($0.iconName) == service && $0.fetchFailure != nil }?.fetchFailure
            if let reason, reason != lastSent[service] { report[service] = reason }
            lastSent[service] = reason
        }
        return report
    }

    static func percentBucket(_ percent: Int?) -> String {
        guard let percent else { return "unknown" }
        return switch percent {
        case 0: "empty"
        case 1...5: "1_5"
        case 6...10: "6_10"
        case 11...15: "11_15"
        case 16...50: "16_50"
        case 51...100: "51_100"
        default: "unknown"
        }
    }

    static func widgetParameters(families: [String]) -> [String: String] {
        ["widget_small": String(families.filter { $0 == "systemSmall" }.count),
         "widget_medium": String(families.filter { $0 == "systemMedium" }.count)]
    }
}
