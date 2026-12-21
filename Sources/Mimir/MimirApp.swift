import AppKit
import Combine
import MimirShared
import ServiceManagement
import Sparkle
import SwiftUI
import UserNotifications
import WidgetKit

/// Sparkle's dialogs show the plain version names. When two share a name (a local build and the
/// release it was heading for) Sparkle appends the build numbers — "3.0-beta.4 (299999004)" —
/// which only the local build ever triggers, and which reads as noise.
final class PlainVersionDisplay: NSObject, SPUStandardUserDriverDelegate, SUVersionDisplay {
    nonisolated func standardUserDriverRequestsVersionDisplayer() -> (any SUVersionDisplay)? { self }

    nonisolated func formatUpdateVersion(fromUpdate update: SUAppcastItem,
                                         andBundleDisplayVersion inOutBundleDisplayVersion: AutoreleasingUnsafeMutablePointer<NSString>,
                                         withBundleVersion bundleVersion: String) -> String {
        update.displayVersionString
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, SPUUpdaterDelegate, UNUserNotificationCenterDelegate {
    /// Sparkle holds its user-driver delegate weakly.
    private let plainVersions = PlainVersionDisplay()
    private let store = UsageStore()
    /// Borderless translucent panel instead of NSPopover: NSPopover paints an opaque
    /// system background that blocks behind-window blur, so the desktop can never read
    /// through. A custom NSPanel lets our `.behindWindow` glass show the desktop.
    private let panel: NSPanel = {
        let p = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: PopoverMetrics.width, height: 400),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered, defer: false
        )
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = true
        p.level = .statusBar
        p.isMovableByWindowBackground = false
        p.becomesKeyOnlyIfNeeded = true
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        p.hidesOnDeactivate = false
        return p
    }()
    private var statusItem: NSStatusItem?
    private var timer: Timer?
    /// Sleep/wake poll guard (see `WakeScheduling`): when the last poll ran, and when the
    /// repeating timer was due to fire next — a fire far past that means the machine slept.
    private var lastPoll: Date?
    private var nextExpectedFire: Date?
    private var wakeRefresh: DispatchWorkItem?
    private var localEventMonitor: Any?
    private var globalEventMonitor: Any?
    private var resignObserver: NSObjectProtocol?
    private var cancellables: Set<AnyCancellable> = []
    private var updaterController: SPUStandardUpdaterController?
    private var whatsNewWindow: NSWindow?
    // Per-window notification state lives in UserDefaults (see `notifState`), keyed
    // "<service>-5h" / "<service>-weekly" — a relaunch must not re-fire an alert already sent.
    private var iconSource: NSImage?

    /// Handle `mimir://open?app=<provider>` — the deep link the data-unavailable widget/banner taps
    /// into. The widget extension is sandboxed and can't launch another app, so it hands the URL to
    /// this host, which opens the provider's app via `AppTarget`.
    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls where url.scheme == "mimir" && url.host == "open" {
            let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
            guard let app = items.first(where: { $0.name == "app" })?.value else { continue }
            switch DeepLink.action(forApp: app, login: items.contains { $0.name == "login" }) {
            case .openProvider(let provider):
                AppTarget.open(provider)
            case .openLogin(let service):
                AppTarget.openLogin(service)
            case .openSelfAndRefresh:
                // A stale Claude/Codex widget was tapped: open our panel with a user-initiated
                // refresh, which may read Claude Code's keychain and renew stale Codex logins.
                // Force the resulting payload write to reload the widget at once, so the tapped widget
                // visibly refreshes even if the numbers come back unchanged.
                WidgetBridge.forceReloadOnNextUpdate()
                openPanelUserInitiated()
            }
        }
    }

    /// Re-activating an already-running Mimir (Finder, `open -a`, Dock) would make SwiftUI show the
    /// only scene it has — the empty placeholder `Settings` window. There is nothing to reopen; the
    /// app lives in the menu bar.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool { false }

    func applicationDidFinishLaunching(_ notification: Notification) {
        #if DEBUG
        if let shot = ProcessInfo.processInfo.environment["MIMIR_DEMO_SHOT"] {
            DemoShot.render(to: shot)
            NSApp.terminate(nil)
            return
        }
        #endif
        Telemetry.start()
        reportInstalledUpdate()
        refreshTelemetryProperties()
        UNUserNotificationCenter.current().delegate = self
        let previousVersion = UserDefaults.standard.string(forKey: Self.lastLaunchedVersionKey)
        relaunchWidgetExtensionIfUpdated()

        updaterController = SPUStandardUpdaterController(
            startingUpdater: true,
            updaterDelegate: self,
            userDriverDelegate: plainVersions
        )
        // Updates arrive without a dialog: Sparkle looks every six hours and downloads what it
        // finds; the popover then offers the restart (see `willInstallUpdateOnQuit`). Set here
        // rather than in Info.plist because a stored answer to Sparkle's old prompt would win.
        if let updater = updaterController?.updater {
            updater.automaticallyChecksForUpdates = true
            updater.automaticallyDownloadsUpdates = true
            updater.updateCheckInterval = 6 * 60 * 60
        }

        NSApp.setActivationPolicy(.accessory)
        if WhatsNew.isDue(previous: previousVersion, version: Telemetry.appVersion) { showWhatsNew() }

        iconSource = Bundle.main.url(forResource: "MenuIcon", withExtension: "png")
            .flatMap { NSImage(contentsOf: $0) }

        NSApp.publisher(for: \.effectiveAppearance)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.refreshStatusTitle() }
            .store(in: &cancellables)

        UNUserNotificationCenter.current().getNotificationSettings { @Sendable settings in
            guard settings.authorizationStatus == .notDetermined else { return }
            UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
        }

        // Height is driven manually from the measured SwiftUI content (see
        // onContentHeightChange): the panel grows to fit ALL content (no inner
        // scroll), capped only by the screen so it can't run off-screen.
        let host = NSHostingView(
            rootView: PopoverView(
                store: store,
                onDismiss: { [weak self] in self?.hidePanel() },
                onContentHeightChange: { [weak self] height in
                    guard let self else { return }
                    // Cap against the screen the panel actually opens on (the menu-bar
                    // button's screen), not necessarily the main display — otherwise a
                    // short secondary display could let the panel run off its bottom.
                    let panelScreen = self.statusItem?.button?.window?.screen ?? NSScreen.main
                    let screenCap = (panelScreen?.visibleFrame.height ?? 900) - 60
                    let ceiling = min(PopoverMetrics.maxHeight, screenCap)
                    self.resizePanel(toHeight: min(max(height, 80), ceiling))
                },
                settings: PopoverSettings(
                    version: (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "dev",
                    launchAtLogin: { SMAppService.mainApp.status == .enabled },
                    toggleLaunchAtLogin: { [weak self] in self?.toggleLaunchAtLogin() },
                    notifications: { Self.notificationsEnabled },
                    toggleNotifications: { [weak self] in self?.toggleNotifications() },
                    claudeHook: { MimirStatusLineHook.isWired() },
                    toggleClaudeHook: { [weak self] in self?.toggleClaudeHook() },
                    telemetry: { Telemetry.enabled },
                    toggleTelemetry: { [weak self] in self?.toggleTelemetry() },
                    betaChannel: { Self.betaChannelEnabled },
                    toggleBetaChannel: { [weak self] in self?.toggleBetaChannel() },
                    showWhatsNew: { [weak self] in self?.showWhatsNew() },
                    openIssues: { [weak self] in self?.openIssues() },
                    openSupport: { [weak self] in self?.openSupport() },
                    quit: { NSApp.terminate(nil) }
                )
            )
        )
        host.wantsLayer = true
        host.layer?.cornerRadius = 22
        host.layer?.cornerCurve = .continuous
        host.layer?.masksToBounds = true
        panel.contentView = host

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.target = self
        item.button?.action = #selector(togglePopover(_:))
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        statusItem = item

        Telemetry.signal("app_launched")

        poll()
        store.$services
            .receive(on: RunLoop.main)
            .sink { [weak self] services in
                self?.refreshStatusTitle()
                WidgetBridge.update(services)
            }
            .store(in: &cancellables)
        nextExpectedFire = Date().addingTimeInterval(Self.pollInterval)
        timer = Timer.scheduledTimer(withTimeInterval: Self.pollInterval, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                let now = Date()
                let expected = self.nextExpectedFire
                self.nextExpectedFire = now.addingTimeInterval(Self.pollInterval)
                // The run loop delivers one immediate catch-up fire on wake. Polling then races the
                // half-up network and a token that expired mid-sleep, so skip it — the wake observer
                // schedules the real refresh after its grace delay.
                guard !WakeScheduling.isOverdueFire(now: now, expected: expected) else { return }
                self.poll()
            }
        }
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.scheduleWakeRefresh() }
        }

        // Rewrite the statusLine hook script from current code when it's wired, so app upgrades take
        // effect (cheap; touches no settings).
        MimirStatusLineHook.refreshScript()

        maybePromptLaunchAtLogin()
        maybeOfferClaudeHook()
        maybeAskStatusLineDisplayChoices()
    }

    // MARK: - Prompt-free Claude offer

    private static let didOfferClaudeHookKey = "didOfferClaudeHook"

    /// Once, offer to enable prompt-free Claude tracking so Claude's usage updates without the macOS
    /// keychain prompt. Skipped when already wired. Deferred and guarded so it never stacks on the
    /// launch-at-login prompt — if a modal is up, we skip silently (the menu toggle still offers it).
    private func maybeOfferClaudeHook() {
        guard !UserDefaults.standard.bool(forKey: Self.didOfferClaudeHookKey) else { return }
        if MimirStatusLineHook.isWired() {
            UserDefaults.standard.set(true, forKey: Self.didOfferClaudeHookKey)
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            Task { @MainActor in
                guard NSApp.modalWindow == nil else { return }   // don't stack on another prompt
                UserDefaults.standard.set(true, forKey: Self.didOfferClaudeHookKey)
                self?.presentClaudeHookOffer()
            }
        }
    }

    private func presentClaudeHookOffer() {
        let alert = NSAlert()
        alert.messageText = String(localized: "Track Claude without the keychain prompt?")
        alert.informativeText = String(localized: "Mimir can read Claude Code's own usage through a small status-line hook — no keychain permission prompt. It preserves any status line you already use and can be turned off anytime from Mimir's menu.")
        alert.addButton(withTitle: String(localized: "Enable"))
        alert.addButton(withTitle: String(localized: "Not Now"))
        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertFirstButtonReturn {
            toggleClaudeHook()
        }
    }

    // MARK: - Launch at login

    private static let didPromptLaunchAtLoginKey = "didPromptLaunchAtLogin"

    /// On first launch only, ask whether Mimir should open automatically at login.
    /// Deferred briefly so the menu-bar icon is up before the dialog appears.
    private func maybePromptLaunchAtLogin() {
        guard !UserDefaults.standard.bool(forKey: Self.didPromptLaunchAtLoginKey) else { return }
        UserDefaults.standard.set(true, forKey: Self.didPromptLaunchAtLoginKey)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
            Task { @MainActor in self?.presentLaunchAtLoginPrompt() }
        }
    }

    private func presentLaunchAtLoginPrompt() {
        let alert = NSAlert()
        alert.messageText = String(localized: "Launch Mimir at login?")
        alert.informativeText = String(localized: "Mimir can open automatically each time you log in, so your usage is always in the menu bar. You can change this later in System Settings › General › Login Items.")
        alert.addButton(withTitle: String(localized: "Launch at Login"))
        alert.addButton(withTitle: String(localized: "Not Now"))
        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertFirstButtonReturn {
            setLaunchAtLogin(true)
        }
    }

    /// `notify` is on when a person is watching the switch: a login item that silently refuses to
    /// register (an unsigned or relocated build, most often) otherwise reads as a broken checkbox.
    /// The launch-time prompt passes false — there's no switch to explain there.
    private func setLaunchAtLogin(_ enabled: Bool, notify: Bool = false) {
        do {
            if enabled {
                if SMAppService.mainApp.status != .enabled {
                    try SMAppService.mainApp.register()
                }
            } else if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            if notify {
                let alert = NSAlert()
                alert.messageText = String(localized: "Couldn't change the login item")
                alert.informativeText = error.localizedDescription
                NSApp.activate(ignoringOtherApps: true)
                alert.runModal()
            }
            Telemetry.recordLoginItemFailure(registering: enabled)
            return
        }
        let active = SMAppService.mainApp.status == .enabled
        Telemetry.setUserProperty(active ? "1" : "0", forName: "launch_at_login")
        Telemetry.signal("settings_changed", parameters: ["setting": "launch_at_login"])
    }

    func applicationWillTerminate(_ notification: Notification) {
        timer?.invalidate()
        stopPopoverDismissMonitors()
    }

    /// The settings menu. One definition, two ways in: the gear in the popover header and a right
    /// click on the status item — they must not drift apart.
    private func settingsMenu() -> NSMenu {
        let menu = NSMenu()

        func toggle(_ title: String, _ action: Selector, on: Bool) {
            let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
            item.target = self
            item.state = on ? .on : .off
            menu.addItem(item)
        }

        toggle(String(localized: "Open at login"), #selector(toggleLaunchAtLogin),
               on: SMAppService.mainApp.status == .enabled)
        toggle(String(localized: "Notifications"), #selector(toggleNotifications),
               on: Self.notificationsEnabled)
        // Prompt-free Claude: a statusLine hook lets Mimir read Claude Code's own usage without ever
        // touching the keychain (no macOS permission prompt). Checkbox reflects whether it's wired.
        toggle(String(localized: "Prompt-free Claude tracking"), #selector(toggleClaudeHook),
               on: MimirStatusLineHook.isWired())
        // Kept in the menu although it wasn't in the brief: it is the only way to opt out of
        // telemetry, and a privacy control the user can't reach is not a privacy control.
        toggle(String(localized: "Usage and crash reports"), #selector(toggleTelemetry),
               on: Telemetry.enabled)

        menu.addItem(.separator())

        let version = (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "dev"
        // With notes in the bundle the item opens them; a beta or a local build only names its version.
        let hasNotes = !WhatsNew.sections.isEmpty
        let update = NSMenuItem(
            title: hasNotes ? "\(String(localized: "What's New")) · \(version)"
                            : "\(String(localized: "Version")) \(version)",
            action: hasNotes ? #selector(showWhatsNew) : nil, keyEquivalent: "")
        update.target = self
        menu.addItem(update)

        let report = NSMenuItem(title: String(localized: "Report an issue"),
                                action: #selector(openIssues), keyEquivalent: "")
        report.target = self
        menu.addItem(report)

        let support = NSMenuItem(title: String(localized: "Support"),
                                 action: #selector(openSupport), keyEquivalent: "")
        support.target = self
        menu.addItem(support)

        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: String(localized: "Quit Mimir"),
                                action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        return menu
    }

    /// Right click on the status item. `statusItem.menu` is set only transiently so a left click
    /// still toggles the panel.
    private func showStatusMenu() {
        guard let item = statusItem else { return }
        item.menu = settingsMenu()
        item.button?.performClick(nil)
        item.menu = nil
    }

    @objc func openIssues() {
        Telemetry.signal("link_tapped", parameters: ["target": "issues"])
        NSWorkspace.shared.open(URL(string: "https://github.com/erayendes/mimir/issues/new?template=bug_report.yml")!)
    }

    @objc func openSupport() { openSupportPage(target: "support") }

    private func openSupportPage(target: String) {
        Telemetry.signal("link_tapped", parameters: ["target": target])
        NSWorkspace.shared.open(URL(string: "https://buymeacoffee.com/erayendes")!)
    }

    @objc func showWhatsNew() {
        let sections = WhatsNew.sections
        guard !sections.isEmpty else { return }
        Telemetry.signal("whats_new_shown")
        let window = whatsNewWindow ?? {
            let window = NSWindow(contentViewController: NSHostingController(rootView: WhatsNewView(
                version: Telemetry.appVersion, sections: sections,
                support: { [weak self] in self?.openSupportPage(target: "whats_new_support") })))
            window.styleMask = [.titled, .closable]
            window.title = String(localized: "What's New")
            window.isReleasedWhenClosed = false
            window.center()
            return window
        }()
        whatsNewWindow = window
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    @objc func toggleLaunchAtLogin() {
        setLaunchAtLogin(SMAppService.mainApp.status != .enabled, notify: true)
    }

    /// Which Sparkle channels this install accepts. An appcast item with no channel is the default
    /// one and reaches everybody; a beta item carries `beta` and reaches only the installs that ask
    /// for it here. Asked on every check, so switching the setting takes effect immediately.
    ///
    /// Build numbers put a beta just under the final it leads to and above the last stable release
    /// (see `script/build_number.sh`), so joining moves you along 3.0-beta.1 → beta.2 → 3.0,
    /// and a 2.24 shipped meanwhile is behind you rather than an update. Leaving the channel does
    /// not roll you back — Sparkle never downgrades — so a beta install simply waits for the final.
    func allowedChannels(for updater: SPUUpdater) -> Set<String> {
        Self.betaChannelEnabled ? ["beta"] : []
    }

    private static let pendingUpdateKey = "telemetry.pendingSparkleUpdate"

    func updater(_ updater: SPUUpdater, willInstallUpdate item: SUAppcastItem) {
        rememberUpdate(item)
    }

    func updater(_ updater: SPUUpdater, willInstallUpdateOnQuit item: SUAppcastItem,
                 immediateInstallationBlock: @escaping () -> Void) -> Bool {
        rememberUpdate(item)
        // Ours to offer: the popover shows "ready" with a restart button. Returning true also keeps
        // Sparkle from raising its own dialog later; it still installs on quit if nobody clicks.
        store.readyUpdate = (item.displayVersionString, immediateInstallationBlock)
        return true
    }

    private func rememberUpdate(_ item: SUAppcastItem) {
        guard Telemetry.collecting else { return }
        UserDefaults.standard.set(["from": Telemetry.appVersion, "build": item.versionString],
                                  forKey: Self.pendingUpdateKey)
    }

    private func reportInstalledUpdate() {
        let defaults = UserDefaults.standard
        guard let pending = defaults.dictionary(forKey: Self.pendingUpdateKey) as? [String: String] else { return }
        defaults.removeObject(forKey: Self.pendingUpdateKey)
        guard let from = pending["from"], let build = pending["build"],
              build == Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String else { return }
        Telemetry.signal("update_installed", parameters: ["from": from, "to": Telemetry.appVersion])
    }

    /// Off unless the user opted in; the key only ever records joining.
    private static let betaChannelKey = "betaChannelEnabled"
    static var betaChannelEnabled: Bool {
        UserDefaults.standard.bool(forKey: betaChannelKey)
    }

    @objc func toggleBetaChannel() {
        let joining = !Self.betaChannelEnabled
        UserDefaults.standard.set(joining, forKey: Self.betaChannelKey)
        Telemetry.updateReleaseChannel()
        Telemetry.signal("settings_changed", parameters: ["setting": "beta_channel"])
        Telemetry.signal("beta_channel", parameters: ["joined": joining ? "1" : "0"])
        // Joining is a request for the beta, so go and look for it now rather than at the next tick.
        if joining { updaterController?.updater.checkForUpdatesInBackground() }
    }

    /// Notifications are on until the user says otherwise; the key only ever records a refusal.
    private static let notificationsKey = "notificationsEnabled"
    static var notificationsEnabled: Bool {
        UserDefaults.standard.object(forKey: notificationsKey) as? Bool ?? true
    }

    /// Switching notifications on is only half the story: macOS has its own permission, and Mimir
    /// can't grant it. If it was refused, the switch would sit there reading "on" while nothing
    /// ever arrived — so send the user to the one place that can change it. A first-time "not
    /// determined" is just asked for.
    @objc func toggleNotifications() {
        let turningOn = !Self.notificationsEnabled
        UserDefaults.standard.set(turningOn, forKey: Self.notificationsKey)
        Telemetry.signal("settings_changed", parameters: ["setting": "notifications"])
        guard turningOn else { return }

        UNUserNotificationCenter.current().getNotificationSettings { @Sendable settings in
            switch settings.authorizationStatus {
            case .notDetermined:
                UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
            case .denied:
                Task { @MainActor in Self.openNotificationSettings() }
            default:
                break
            }
        }
    }

    /// The Notifications pane, scrolled to Mimir when macOS accepts the anchor; the pane itself
    /// otherwise. Both beat leaving someone to find it.
    @MainActor
    private static func openNotificationSettings() {
        let id = Bundle.main.bundleIdentifier ?? ""
        let deep = "x-apple.systempreferences:com.apple.Notifications-Settings.extension?id=\(id)"
        if let url = URL(string: deep), NSWorkspace.shared.open(url) { return }
        if let pane = URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension") {
            NSWorkspace.shared.open(pane)
        }
    }

    @objc func toggleTelemetry() {
        Telemetry.setEnabled(!Telemetry.enabled)
        if Telemetry.enabled {
            refreshTelemetryProperties()
            Telemetry.signal("telemetry_enabled")
            Telemetry.signal("settings_changed", parameters: ["setting": "telemetry"])
        } else {
            UserDefaults.standard.removeObject(forKey: Self.pendingUpdateKey)
        }
    }

    /// Toggle the prompt-free Claude statusLine hook. Enabling chains any existing statusLine and
    /// modifies ~/.claude/settings.json, so it's a deliberate user action here; disabling restores it.
    /// After wiring, kick a refresh so Claude's card can pick up the hook file on the next tick.
    @objc func toggleClaudeHook() {
        let outcome: MimirStatusLineHook.Outcome
        if MimirStatusLineHook.isWired() {
            outcome = MimirStatusLineHook.disable()
        } else {
            let claudeMode = MimirStatusLineHook.hasExistingStatusLine()
                ? statusLineDisplayMode(title: String(localized: "Claude Code already has a status line."))
                : .keepCurrent
            let agyMode = AntigravityStatusLineHook().hasExistingStatusLine
                ? statusLineDisplayMode(title: String(localized: "Antigravity's agy already has a status line."))
                : .keepCurrent
            outcome = MimirStatusLineHook.enable(displayMode: claudeMode, antigravityDisplayMode: agyMode)
        }
        switch outcome {
        case .failed(let why):
            let alert = NSAlert()
            alert.messageText = String(localized: "Couldn't update Claude tracking")
            alert.informativeText = why
            NSApp.activate(ignoringOtherApps: true)
            alert.runModal()
        case .enabled, .chained, .alreadyOn:
            noteHookChange(on: true)
            store.refresh(userInitiated: true)
        case .disabled:
            noteHookChange(on: false)
            store.refresh()
        }
    }

    private func noteHookChange(on: Bool) {
        let value = on ? "1" : "0"
        Telemetry.setUserProperty(value, forName: "claude_hook")
        Telemetry.signal("claude_hook_changed", parameters: ["on": value])
        Telemetry.signal("settings_changed", parameters: ["setting": "claude_hook"])
    }

    /// Ask legacy installs after startup, waiting for any other launch prompt to finish.
    private func maybeAskStatusLineDisplayChoices() {
        guard MimirStatusLineHook.isWired() else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            guard let self, MimirStatusLineHook.isWired() else { return }
            guard NSApp.modalWindow == nil else {
                self.maybeAskStatusLineDisplayChoices()
                return
            }
            if MimirStatusLineHook.needsDisplayChoice() {
                let mode = self.statusLineDisplayMode(title: String(localized: "Claude Code already has a status line."))
                MimirStatusLineHook.setDisplayMode(mode)
                Telemetry.signal("settings_changed", parameters: ["setting": "claude_status_line"])
            }
            let agy = AntigravityStatusLineHook()
            if MimirStatusLineHook.isWired(), agy.needsDisplayChoice {
                let mode = self.statusLineDisplayMode(title: String(localized: "Antigravity's agy already has a status line."))
                agy.setDisplayMode(mode)
                Telemetry.signal("settings_changed", parameters: ["setting": "antigravity_status_line"])
            }
        }
    }

    private func statusLineDisplayMode(title: String) -> StatusLineDisplayMode {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = String(localized: "How should Mimir's line appear? Turning this off brings your line back.")
        alert.addButton(withTitle: String(localized: "Show Both"))
        alert.addButton(withTitle: String(localized: "Use Mimir's"))
        alert.addButton(withTitle: String(localized: "Keep Current"))
        NSApp.activate(ignoringOtherApps: true)
        switch alert.runModal() {
        case .alertFirstButtonReturn: return .showBoth
        case .alertSecondButtonReturn: return .useMimir
        default: return .keepCurrent
        }
    }

    private func refreshTelemetryProperties() {
        guard Telemetry.collecting else { return }
        Telemetry.setUserProperty(MimirStatusLineHook.isWired() ? "1" : "0", forName: "claude_hook")
        Telemetry.setUserProperty(SMAppService.mainApp.status == .enabled ? "1" : "0", forName: "launch_at_login")
        WidgetCenter.shared.getCurrentConfigurations { result in
            guard case .success(let configurations) = result else { return }
            let counts = Telemetry.widgetParameters(families: configurations.map { "\($0.family)" })
            DispatchQueue.main.async {
                for (name, value) in counts { Telemetry.setUserProperty(value, forName: name) }
            }
        }
    }

    @objc private func togglePopover(_ sender: Any?) {
        // Right-click opens the menu instead of the panel.
        if NSApp.currentEvent?.type == .rightMouseUp {
            showStatusMenu()
            return
        }
        if panel.isVisible {
            hidePanel()
            return
        }
        // The same click that reaches this action has usually already closed the panel: clicking the
        // status item deactivates the app (the menu bar's own process takes over), and the
        // resign-active observer — plus the outside-click monitors — hide the panel before the
        // button's action fires. `panel.isVisible` is then false and the click reads as "open",
        // so the panel shut and reopened in one click and never toggled. Anything that closed the
        // panel a moment ago was this click, so treat it as the close it was.
        guard Date().timeIntervalSince(lastPanelHide) > 0.3 else { return }
        openPanelUserInitiated()
    }

    /// Show the panel with a user-initiated refresh. Opening the panel is a deliberate user action,
    /// so this refresh is allowed to read Claude Code's keychain item if needed (the only path that
    /// can prompt); the 60s background timer and the launch refresh stay prompt-free. Shared by the
    /// menu-bar click and the stale-widget deep link.
    private func openPanelUserInitiated() {
        Telemetry.signal("popover_opened")
        store.refresh(userInitiated: true)
        refreshStatusTitle()
        showPanel()
    }

    /// Position the panel just below the menu-bar button, clamped to the screen, and show it.
    private func showPanel() {
        guard let button = statusItem?.button, let buttonWindow = button.window else { return }
        let onScreen = buttonWindow.convertToScreen(button.convert(button.bounds, to: nil))
        let width = PopoverMetrics.width
        let height = panel.frame.height > 80 ? panel.frame.height : 400
        let topY = onScreen.minY - 6
        var x = onScreen.midX - width / 2
        if let screen = buttonWindow.screen ?? NSScreen.main {
            let vf = screen.visibleFrame
            x = min(max(x, vf.minX + 8), vf.maxX - width - 8)
        }
        panel.setFrame(NSRect(x: x, y: topY - height, width: width, height: height), display: true)
        panel.orderFrontRegardless()
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKey()
        startPopoverDismissMonitors()
    }

    private func hidePanel() {
        panel.orderOut(nil)
        lastPanelHide = Date()
        stopPopoverDismissMonitors()
    }

    /// When the panel last closed, so a status-item click that already dismissed it isn't read as a
    /// request to open it again. See `togglePopover`.
    private var lastPanelHide = Date.distantPast

    /// Grow/shrink to fit content, keeping the top edge fixed so the panel hangs down
    /// from the menu bar rather than drifting.
    private func resizePanel(toHeight h: CGFloat) {
        var frame = panel.frame
        guard abs(frame.height - h) > 0.5 else { return }
        frame.origin.y = frame.maxY - h
        frame.size.height = h
        panel.setFrame(frame, display: true)
    }

    private func startPopoverDismissMonitors() {
        stopPopoverDismissMonitors()

        localEventMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .keyDown]) { [weak self] event in
            guard let self else { return event }
            guard self.panel.isVisible else { return event }

            // Escape closes the panel and the keystroke is swallowed.
            if event.type == .keyDown {
                if event.keyCode == 53 { self.hidePanel(); return nil }
                return event
            }

            if event.window === self.panel { return event }
            if event.window === self.statusItem?.button?.window { return event }

            self.hidePanel()
            return event
        }

        globalEventMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            Task { @MainActor in
                self?.hidePanel()
            }
        }

        // Unlike the old transient NSPopover, a bare NSPanel won't auto-close when the
        // app loses focus. Mouse-driven switches are caught by the global monitor above;
        // this covers the keyboard/Spaces paths (Cmd-Tab, Mission Control) that produce
        // no outside mouse-down, so the panel can't be left floating across Spaces.
        resignObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didResignActiveNotification, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.hidePanel() }
        }
    }

    private func stopPopoverDismissMonitors() {
        if let localEventMonitor {
            NSEvent.removeMonitor(localEventMonitor)
            self.localEventMonitor = nil
        }

        if let globalEventMonitor {
            NSEvent.removeMonitor(globalEventMonitor)
            self.globalEventMonitor = nil
        }

        if let resignObserver {
            NotificationCenter.default.removeObserver(resignObserver)
            self.resignObserver = nil
        }
    }

    static let pollInterval: TimeInterval = 60

    private func poll() {
        lastPoll = Date()
        store.refresh()
        refreshStatusTitle()
    }

    /// On wake, hold the first poll for `graceDelay` and only run it if the data is actually
    /// stale — a short nap needs no off-schedule refresh.
    private func scheduleWakeRefresh() {
        wakeRefresh?.cancel()
        let work = DispatchWorkItem { [weak self] in
            Task { @MainActor in
                guard let self else { return }
                guard WakeScheduling.shouldRefreshAfterWake(lastPoll: self.lastPoll, now: Date(),
                                                            pollInterval: Self.pollInterval) else { return }
                self.poll()
            }
        }
        wakeRefresh = work
        DispatchQueue.main.asyncAfter(deadline: .now() + WakeScheduling.graceDelay, execute: work)
    }

    private func refreshStatusTitle() {
        let image = buildMenuBarImage()
        statusItem?.button?.image = image
        statusItem?.button?.contentTintColor = nil
        statusItem?.button?.title = ""
        statusItem?.button?.imagePosition = .imageOnly
        statusItem?.button?.toolTip = "mimir by milowda"
        statusItem?.length = image.size.width + 6
        checkNotifications()
    }

    /// Menu-bar image: the Mimir glyph alone, as a template — its detail is cut out in transparency,
    /// so the system tints it for light and dark and dims it on an inactive display's menu bar. The
    /// source PNG carries wide transparent margins, so only the glyph's own bounds are drawn.
    private func buildMenuBarImage() -> NSImage {
        // Glyph bounds inside the 1024×1024 source (bottom-left origin), with a hair of margin.
        let glyph = NSRect(x: 270, y: 140, width: 490, height: 738)
        let height: CGFloat = 18
        let width = ceil(height * glyph.width / glyph.height)
        let img = NSImage(size: NSSize(width: width, height: height), flipped: false) { [iconSource] rect in
            guard let ctx = NSGraphicsContext.current else { return true }
            ctx.imageInterpolation = .high
            iconSource?.draw(in: rect, from: glyph, operation: .sourceOver, fraction: 1.0)
            return true
        }
        img.isTemplate = true
        return img
    }

    private enum QuotaWindow {
        case fiveHour, weekly
        var suffix: String { self == .fiveHour ? "5h" : "weekly" }
        var lowThreshold: Int { self == .fiveHour ? 15 : 10 }
    }

    private func checkNotifications() {
        guard Self.notificationsEnabled else { return }
        // Only the account-level 5h + weekly windows of genuinely LIVE services notify here. The
        // `!isStale` guard is load-bearing: a card served from a snapshot / a refilled estimate is
        // `isStale`, so a low alert is never raised off an inferred number. Refills fire off the
        // window's reset clock (see `fireRefillIfDue`), so a reading flickering back to 100 can't
        // announce one. Antigravity has no service-level windows: each group row (Gemini, Claude)
        // is its own window, read live from the app or `agy`.
        for service in store.services where service.isAvailable && !service.isStale {
            if service.name == "Antigravity" {
                for row in service.models where row.valueText == nil {
                    guard let window = row.window else { continue }
                    // "Claude (AGY)" so it isn't read as Claude Code.
                    let title = row.name == "Claude" ? "Claude (AGY)" : row.name
                    evaluateWindow(name: "Antigravity \(row.name)", service: service.iconName, title: title, account: service.account?.email,
                                   window: window == .session ? .fiveHour : .weekly,
                                   percent: row.remainingPercent, resetAt: row.resetAt)
                }
                continue
            }
            evaluateWindow(name: service.name, service: service.iconName, title: service.providerTitle, account: service.account?.email,
                           window: .fiveHour,
                           percent: service.sessionRemainingPercent, resetAt: service.sessionResetAt)
            evaluateWindow(name: service.name, service: service.iconName, title: service.providerTitle, account: service.account?.email,
                           window: .weekly,
                           percent: service.weeklyRemainingPercent, resetAt: service.weeklyResetAt,
                           windowSeconds: service.weeklyWindowSeconds)
        }
        checkResetCreditExpiry()
    }

    /// A reset credit lapses unused if it isn't spent, and it's worth most on a window that's spent
    /// but not about to reset on its own — so warn while there's still time to use one: 1 day, 5 hours
    /// and 1 hour before a card's FIRST credit expires. Per card, so the notice names whose credit it
    /// is. The last-fired stamp pins the expiry it belongs to, so a newly granted credit starts a fresh
    /// set of three and a relaunch doesn't re-fire the same one.
    private func checkResetCreditExpiry() {
        for service in store.services where service.isAvailable && !service.isStale {
            let rows = service.models.filter { $0.valueText != nil && $0.resetAt != nil }
            guard let expiresAt = rows.compactMap(\.resetAt).min() else { continue }

            let remaining = expiresAt.timeIntervalSinceNow
            guard remaining > 0,
                  let threshold = Self.resetCreditThresholds.first(where: { remaining <= $0 }) else { continue }

            let key = "\(Self.resetCreditNotifiedKey).\(service.name)"
            let stamp = "\(Int(expiresAt.timeIntervalSince1970))-\(Int(threshold))"
            guard UserDefaults.standard.string(forKey: key) != stamp else { continue }
            UserDefaults.standard.set(stamp, forKey: key)

            sendNotification(
                identifier: "\(service.name)-resetcredit-\(Int(threshold))",
                service: service.iconName, window: "none", kind: .resetcredit, percent: nil,
                emoji: "⏳",
                title: String(format: String(localized: "%@ reset credit expires in %@"),
                              service.providerTitle, TimeFormatter.duration(from: remaining)),
                body: Self.withAccount(String(localized: "Spend it now and the window resets; unused, it lapses."),
                                       service.account?.email)
            )
        }
    }

    /// Ascending, so `first(where:)` picks the tightest bracket the countdown has entered.
    private static let resetCreditThresholds: [TimeInterval] = [3_600, 5 * 3_600, 86_400]
    private static let resetCreditNotifiedKey = "resetCreditNotified"

    /// HH:mm for the 5-hour low notification's reset clock.
    private static let clockFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f
    }()

    // MARK: - Persisted per-window notification state

    /// One `UserDefaults` number per field, namespaced by the window key ("Codex-weekly.armed").
    /// Fields: `armed` (the reset we're waiting to announce), `announced` (the one already announced),
    /// `low` (the reset whose low alert already went out), `depleted` (1 once the window was really
    /// run down). Kept on disk because these alerts are once-per-window, not once-per-launch: in
    /// memory, every relaunch re-sent the same "running out" notice.
    private func notifState(_ key: String, _ field: String) -> Double {
        UserDefaults.standard.double(forKey: "notif.\(key).\(field)")
    }

    private func setNotifState(_ key: String, _ field: String, _ value: Double) {
        UserDefaults.standard.set(value, forKey: "notif.\(key).\(field)")
    }

    /// Announce a refill when the armed reset has passed — only for a window that was run down first —
    /// then disarm so the next one can arm cleanly.
    /// After an in-place update (Sparkle, or a manual replace) two things go stale: the widget
    /// extension process WidgetKit launched at login keeps running the *old* binary against a bundle
    /// that no longer exists on disk (every render blank — no crash, no log), and PlugInKit keeps the
    /// old appex's registration, so a widget family added in the update (Medium in 2.18) never
    /// appears in the gallery. Reloading timelines fixes neither. So, on a version change: re-register
    /// the appex (`pluginkit -a`, public CLI — PlugInKit and chronod pick the new bundle up), kill our
    /// own stale process (WidgetKit respawns it from the new bundle on the next reload, requested
    /// right away). Gated on the version so a routine launch doesn't flicker the widgets.
    private static let lastLaunchedVersionKey = "widget.lastLaunchedVersion"

    private func relaunchWidgetExtensionIfUpdated() {
        let key = Self.lastLaunchedVersionKey
        // The build number too: every local build shares the release's version, and a rebuild
        // installed over the last one left the widget running the replaced binary, blank.
        let info = Bundle.main.infoDictionary
        let current = "\(info?["CFBundleShortVersionString"] as? String ?? "") (\(info?["CFBundleVersion"] as? String ?? ""))"
        guard UserDefaults.standard.string(forKey: key) != current else { return }
        UserDefaults.standard.set(current, forKey: key)
        let appex = Bundle.main.bundleURL.appendingPathComponent("Contents/PlugIns/MimirWidgetExtension.appex").path
        for (tool, args) in [("/usr/bin/pluginkit", ["-a", appex]), ("/usr/bin/pkill", ["-f", appex])] {
            let p = Process()
            p.executableURL = URL(fileURLWithPath: tool)
            p.arguments = args
            try? p.run()
            p.waitUntilExit()
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func fireRefillIfDue(key: String, service: String, bucket: String, percent: Int,
                                 title: String, body: String) {
        let armed = notifState(key, "armed")
        let now = Date().timeIntervalSince1970
        guard refillIsDue(armed: armed, announced: notifState(key, "announced"), now: now) else { return }
        // Only announce a reset we learn about promptly. After a restart or a long sleep the arming
        // can be hours stale, and the window has been running (and spending) ever since — announcing
        // "back to 100%" then contradicts the live reading the user is looking at. Past the grace
        // period, clear the arming silently so the next reset still arms.
        if now - armed <= Self.refillGrace, notifState(key, "depleted") == 1 {
            sendNotification(identifier: "\(key)-refilled", service: service, window: bucket, kind: .refilled,
                             percent: percent, emoji: "🔋", title: title, body: body)
        }
        setNotifState(key, "announced", armed)
        setNotifState(key, "depleted", 0)
        setNotifState(key, "armed", 0)
    }

    /// How late a refill may be announced. Generous next to the 60-second poll — a brief sleep or a
    /// slow first fetch still gets its notice — but short enough that a relaunch hours later doesn't.
    private static let refillGrace: TimeInterval = 900

    private func armNextReset(key: String, resetAt: Date?) {
        guard let stamp = nextArmedReset(armed: notifState(key, "armed"),
                                         announced: notifState(key, "announced"),
                                         resetAt: resetAt, now: Date()) else { return }
        setNotifState(key, "armed", stamp)
    }

    /// The title names the model only; the login goes at the end of the text, to keep both short.
    private static func withAccount(_ body: String, _ email: String?) -> String {
        email.map { "\(body) (\($0))" } ?? body
    }

    private func evaluateWindow(name: String, service: String, title: String, account: String?, window: QuotaWindow, percent: Int?, resetAt: Date?,
                                windowSeconds: TimeInterval? = nil) {
        guard let percent else { return }
        let key = "\(name)-\(window.suffix)"
        // A window longer than a week is the ChatGPT Go monthly quota, not a weekly one — say so, and
        // report it as its own telemetry bucket rather than folding it into "weekly".
        let isMonthly = window == .weekly && (windowSeconds ?? 0) > 8 * 86_400
        let bucket = isMonthly ? "monthly" : window.suffix
        // The 5h window keeps its flat 15%; a longer one scales its threshold by length (see
        // `lowQuotaThreshold`) so a 30-day quota doesn't warn on day three.
        let lowThreshold = window == .fiveHour
            ? window.lowThreshold
            : lowQuotaThreshold(windowSeconds: windowSeconds, base: window.lowThreshold)
        let label = window == .fiveHour ? String(localized: "5s")
            : isMonthly ? String(localized: "30g") : String(localized: "7g")

        // A refill notice is only meaningful on a window that was actually run down first: spent for
        // the 5h one, below its low threshold for the longer one.
        if window == .fiveHour ? percent < 1 : percent <= lowThreshold {
            setNotifState(key, "depleted", 1)
        }

        // Refill: the window's reset came round. Fires once per reset, on the clock rather than on the
        // percent — a reading flickering back to 100 is not a reset.
        fireRefillIfDue(
            key: key, service: service, bucket: bucket, percent: percent,
            title: "\(title) \(label)",
            body: Self.withAccount(window == .fiveHour ? String(localized: "Your 5-hour quota is back to 100%. Pick up where you left off.")
                : isMonthly ? String(localized: "Your monthly quota is back to 100%. Pick up where you left off.")
                : String(localized: "Your weekly quota is back to 100%. Pick up where you left off."), account)
        )
        armNextReset(key: key, resetAt: resetAt)

        // Low: crossed below the threshold. Warn once per window — the stored stamp is the reset the
        // warning belongs to, so the next window warns again and a relaunch inside this one doesn't.
        // A service that reports no reset at all stores 0 and so warns only once, until one appears.
        let lowKey = "notif.\(key).low"
        let resetStamp = resetAt?.timeIntervalSince1970 ?? 0
        let storedWarned = UserDefaults.standard.object(forKey: lowKey) as? Double
        let lastWarned = lowWarnedResetOnceKnown(lastWarnedReset: storedWarned, resetStamp: resetStamp,
                                                 isLow: percent <= lowThreshold,
                                                 now: Date().timeIntervalSince1970)
        if lastWarned != storedWarned {
            if let lastWarned { UserDefaults.standard.set(lastWarned, forKey: lowKey) }
            else { UserDefaults.standard.removeObject(forKey: lowKey) }
        }
        // Inclusive: a 30-day window's threshold is 5, and an account sitting at exactly 5% is the
        // case the warning exists for — a strict `<` waited for 4% before saying anything.
        // A window refilling within 15 minutes needs no warning: it would only be noise.
        guard percent <= lowThreshold,
              resetAt.map({ $0.timeIntervalSinceNow > 15 * 60 }) ?? true,
              lowAlertIsDue(lastWarnedReset: lastWarned,
                            resetStamp: resetStamp, now: Date().timeIntervalSince1970) else { return }
        UserDefaults.standard.set(resetStamp, forKey: lowKey)

        let duration = resetAt.map { TimeFormatter.duration(from: $0.timeIntervalSinceNow) }
        let body: String
        if let resetAt, let duration {
            // 5h adds the reset clock (it's today); weekly/monthly is days out, so just the countdown.
            body = window == .fiveHour
                ? String(format: String(localized: "Renews in ~%@, at %@."), duration, Self.renewalClock(resetAt))
                : String(format: String(localized: "Renews in ~%@."), duration)
        } else {
            body = String(format: String(localized: "Your %@ quota is running out."), label)
        }
        sendNotification(
            identifier: key,
            service: service, window: bucket, kind: .low, percent: percent,
            emoji: "🪫",
            title: String(format: String(localized: "%@ %@ quota: %d%%"), title, label, percent),
            body: Self.withAccount(body, account)
        )
    }

    /// "22:40", or in Turkish "22:40'ta": the case ending follows how the time is read aloud.
    private static func renewalClock(_ date: Date) -> String {
        let clock = clockFormatter.string(from: date)
        guard Bundle.main.preferredLocalizations.first == "tr" else { return clock }
        let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
        return "\(clock)'\(turkishLocativeSuffix(hour: parts.hour ?? 0, minute: parts.minute ?? 0))"
    }

    private static let notificationClock: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "HH:mm"; return f
    }()

    private enum NotificationKind: String {
        case low, refilled, resetcredit
    }

    /// With a delegate set, a notification arriving while Mimir is frontmost (the panel is open) is
    /// shown only if this says so; leaving it out silenced those banners and sounds.
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification) async
        -> UNNotificationPresentationOptions {
        [.banner, .sound, .list]
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            didReceive response: UNNotificationResponse) async {
        guard response.actionIdentifier == UNNotificationDefaultActionIdentifier,
              let raw = response.notification.request.content.userInfo["kind"] as? String,
              let kind = NotificationKind(rawValue: raw) else { return }
        await Telemetry.signal("notification_clicked", parameters: ["kind": kind.rawValue])
    }

    private func sendNotification(identifier: String, service: String, window: String, kind: NotificationKind,
                                  percent: Int?, emoji: String, title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.userInfo = ["kind": kind.rawValue]
        // Stamp the send time: the stacked banner shows no age, so "quota ready" read the same
        // whether it arrived a minute or four hours ago.
        content.title = "\(emoji) \(Self.notificationClock.string(from: Date())): \(title)"
        content.body = body
        content.sound = .default
        let req = UNNotificationRequest(identifier: identifier, content: content, trigger: nil)
        let parameters = ["service": Telemetry.serviceName(service) ?? "unknown", "window": window,
                          "kind": kind.rawValue, "percent_bucket": Telemetry.percentBucket(percent)]
        UNUserNotificationCenter.current().add(req, withCompletionHandler: Self.notificationAdded(parameters))
    }

    /// UserNotifications runs this on its own queue: a main-actor closure traps there (3.3.1 crashed so).
    static func notificationAdded(_ parameters: [String: String]) -> @Sendable (Error?) -> Void {
        { error in
            guard error == nil else { return }
            Task { @MainActor in Telemetry.signal("notification_sent", parameters: parameters) }
        }
    }
}
