import Foundation
import FirebaseAnalytics
import FirebaseCore
import FirebaseCrashlytics

enum Telemetry {
    static let enabledKey = "telemetry.enabled"
    static var enabled: Bool {
        UserDefaults.standard.object(forKey: enabledKey) as? Bool ?? true
    }

    static var isDevBuild: Bool {
        #if DEBUG
        return true
        #else
        let info = Bundle.main.infoDictionary
        return (info?["MimirLocalBuild"] as? Bool ?? false) || info?["CFBundleShortVersionString"] == nil
        #endif
    }

    static func shouldSend(isDev: Bool, enabled: Bool) -> Bool { !isDev && enabled }

    static var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "internal"
    }

    @MainActor private static var started = false
    @MainActor private static var previousProviders: [String]?
    @MainActor static var collecting: Bool { started && shouldSend(isDev: isDevBuild, enabled: enabled) }

    @MainActor static func start() {
        configure(discardPendingReports: false)
    }

    @MainActor private static func configure(discardPendingReports: Bool) {
        guard shouldSend(isDev: isDevBuild, enabled: enabled),
              Bundle.main.url(forResource: "GoogleService-Info", withExtension: "plist") != nil else { return }
        if !started {
            // AppKit reads this as a user default, not from Info.plist: without it an uncaught exception
            // on the main thread is logged and swallowed instead of reaching Crashlytics as a crash.
            UserDefaults.standard.register(defaults: ["NSApplicationCrashOnExceptions": true])
            FirebaseApp.configure()
            started = true
            // The SDK's automatic crash uploader only honours opt-out on its next launch.
            // Keep it off in Info.plist and release cached reports under the current preference.
            let crashes = Crashlytics.crashlytics()
            if discardPendingReports { crashes.deleteUnsentReports() } else { crashes.sendUnsentReports() }
        }
        Analytics.setDefaultEventParameters(commonParameters)
        Analytics.setAnalyticsCollectionEnabled(true)
        setUserProperty(commonParameters["release_channel"], forName: "release_channel")
        Crashlytics.crashlytics().setCustomValue(commonParameters["release_channel"], forKey: "release_channel")
    }

    @MainActor private static var commonParameters: [String: String] {
        ["app_version": appVersion,
         "release_channel": releaseChannel(version: appVersion, betaEnabled: AppDelegate.betaChannelEnabled,
                                           local: isDevBuild)]
    }

    @MainActor static func updateReleaseChannel() {
        guard collecting else { return }
        Analytics.setDefaultEventParameters(commonParameters)
        setUserProperty(commonParameters["release_channel"], forName: "release_channel")
        Crashlytics.crashlytics().setCustomValue(commonParameters["release_channel"], forKey: "release_channel")
    }

    @MainActor static func signal(_ name: String, parameters: [String: String] = [:]) {
        guard collecting else { return }
        Analytics.logEvent(name, parameters: parameters.merging(commonParameters) { _, common in common })
    }

    @MainActor static func setUserProperty(_ value: String?, forName name: String) {
        guard collecting else { return }
        Analytics.setUserProperty(value, forName: name)
    }

    @MainActor static func noteProviders(_ services: [ServiceStatus]) {
        guard collecting else { return }
        let names = activeProviderNames(from: services)
        guard previousProviders != names else { return }
        previousProviders = names
        setUserProperty(names.isEmpty ? "none" : names.joined(separator: ","), forName: "providers")
        if names.isEmpty { signal("provider_missing") }
        for service in firstDetections(names, defaults: .standard) {
            signal("provider_detected", parameters: ["service": service])
        }
    }

    @MainActor static func recordLoginItemFailure(registering: Bool) {
        guard collecting else { return }
        let crashes = Crashlytics.crashlytics()
        crashes.log(registering ? "login_item_register_failed" : "login_item_unregister_failed")
        crashes.record(error: NSError(domain: "login_item", code: registering ? 1 : 2))
    }

    @MainActor static func setEnabled(_ on: Bool) {
        UserDefaults.standard.set(on, forKey: enabledKey)
        if on {
            configure(discardPendingReports: true)
        } else if started {
            Analytics.setAnalyticsCollectionEnabled(false)
            Crashlytics.crashlytics().deleteUnsentReports()
            previousProviders = nil
        }
    }
}
