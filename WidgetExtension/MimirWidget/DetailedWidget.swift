import WidgetKit
import SwiftUI
import AppKit

/// The 5-hour session window length — the reset fallback shown when a provider reports no `resetAt`
/// (Claude does this while its 5h window is inactive/full), so the row reads "5h" instead of blank.
private let fiveHourWindow: TimeInterval = 5 * 3600
/// The weekly window length — reset fallback for a metric that represents the weekly (7g) quota
/// (a service with no active 5h window, e.g. Codex since OpenAI's July 2026 removal).
private let weeklyWindow: TimeInterval = 7 * 24 * 3600

/// The pill text for a metric's window: "5h/5s" for the session, else the window's REAL length
/// ("7d", "30d" — OpenAI's Go plan uses a ~30-day window). Falls back to the plain weekly label
/// when the provider reports no length, rather than printing a guessed day count.
private func windowPill(_ m: WindowMetric) -> String {
    guard m.isWeekly else { return String(localized: "widget.window.fiveHour") }
    if let days = quotaWindowDays(m.windowSeconds) {
        return "\(days)\(String(localized: "duration.unit.day"))"
    }
    return String(localized: "widget.window.weekly")
}

/// The reset countdown fallback length matching a metric's window (its real length when known).
private func windowFallback(_ m: WindowMetric) -> TimeInterval {
    guard m.isWeekly else { return fiveHourWindow }
    return m.windowSeconds ?? weeklyWindow
}

// A 5-hour metric paired with its provider's logo, flattened across providers so Small can pick
// one to show.
private struct FlatMetric: Identifiable {
    let id = UUID()
    let iconName: String
    let providerName: String   // for the "{app} kapalı görünüyor" message
    let unavailable: Bool      // live source unreachable too long → render the empty state
    let isStale: Bool          // last-known reading → dim + tap-to-refresh (host renews the token)
    let metric: WindowMetric
    let label: String          // what the header reads: "Claude" for "Claude Work", "Gemini" for a family
    let plan: String?
    let loginNote: String?     // the login is gone → the face says what to run instead of numbers

    /// When the spent window refills (the long one first, as it gates the session). nil = nothing spent.
    func spentAt(_ now: Date) -> Date? {
        let m = metric
        let long = m.isWeekly ? (percent: m.percent, resetAt: m.resetAt)
            : m.weeklyPercent.map { (percent: $0, resetAt: m.weeklyResetAt) }
        return SpentFace.reset(session: m.isWeekly ? nil : (m.percent, m.resetAt), long: long, now: now)
    }
}

/// The app rewrites the payload at least every few minutes while it runs (see `WidgetBridge`), so
/// an older one means Mimir isn't running and the numbers are frozen — show them dimmed and tappable
/// (the tap launches Mimir) rather than as live.
private let payloadMaxAge: TimeInterval = 15 * 60

private extension WindowMetric {
    /// The metric as of `now`: a window whose reset has passed has refilled, so it reads 100% with no
    /// reset (the countdown falls back to the window length) instead of a spent number beside "1m".
    func live(at now: Date) -> WindowMetric {
        var m = self
        if let r = resetAt, r <= now {
            m.percent = 100; m.resetAt = nil
            if isWeekly { m.tone = nil; m.idealPercent = nil; m.note = nil }
        }
        if let r = weeklyResetAt, r <= now {
            m.weeklyPercent = 100; m.weeklyResetAt = nil
            m.tone = nil; m.idealPercent = nil; m.note = nil
        }
        for i in m.chips.indices where m.chips[i].resetAt.map({ $0 <= now }) ?? false {
            m.chips[i].percent = 100; m.chips[i].resetAt = nil; m.chips[i].tone = nil
        }
        return m
    }
}

private extension WidgetPayload {
    /// All 5-hour metrics across available providers, in display order (Claude, Codex, then
    /// Antigravity's Gemini + Claude), as of `now`. Small picks one out of this.
    func fiveHourFlat(at now: Date) -> [FlatMetric] {
        let frozen = now.timeIntervalSince(generatedAt) > payloadMaxAge
        return providers.filter(\.isAvailable)
            .flatMap { p in p.fiveHour.map { FlatMetric(iconName: p.iconName, providerName: p.name, unavailable: p.unavailable, isStale: p.isStale || frozen, metric: $0.live(at: now), label: p.displayLabel($0), plan: p.plan, loginNote: p.loginNote) } }
    }
}

/// Deep link the unavailable empty state taps into: `mimir://open?app=<provider>`. The host app
/// (MimirApp) handles the scheme and launches that provider's app via AppTarget — the widget
/// extension is sandboxed and can't launch another app itself. `login` asks it for the login instead.
private func widgetOpenURL(_ provider: String, login: Bool = false) -> URL? {
    let q = provider.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? provider
    return URL(string: "mimir://open?app=\(q)" + (login ? "&login=1" : ""))
}

struct DetailedWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: MimirEntry

    var body: some View {
        // Guard on the flat list (not just `available`): a provider can be available but carry no
        // 5h metric yet (e.g. right at launch before the first quota read). Empty → EmptyState,
        // never an out-of-range crash.
        if let payload = entry.payload, case let flat = payload.fiveHourFlat(at: entry.date), !flat.isEmpty {
            if let metric = smallMetric(flat) {
                if !metric.unavailable, metric.loginNote != nil || metric.spentAt(entry.date) != nil {
                    PlainFace(metric: metric, now: entry.date)
                } else if family == .systemMedium {
                    MediumView(metric: metric, now: entry.date)
                } else {
                    SmallView(metric: metric, now: entry.date)
                }
            } else {
                EmptyStateView(message: String(localized: "widget.choose"))
            }
        } else {
            EmptyStateView()
        }
    }

    /// Small and Medium show a single model: the one chosen in the widget config, else the most
    /// critical (lowest remaining) one. A choice the snapshot no longer carries (a login that is
    /// gone) is nil — never another account's numbers under the chosen one's name.
    private func smallMetric(_ flat: [FlatMetric]) -> FlatMetric? {
        if let id = entry.selectedLabel {
            return flat.first { ProviderPayload.option(id, matches: $0.providerName, label: $0.metric.label) }
        }
        return flat.min { $0.metric.percent < $1.metric.percent } ?? flat.first
    }
}

// MARK: - Shared bits

private struct Pill: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text)
            .font(.system(size: 9, weight: .semibold))
            .foregroundStyle(Tok.brand)
            .padding(.horizontal, 6).padding(.vertical, 2)
            .background(Capsule().fill(Tok.badgeBg))
    }
}

/// The header's left side: logo, name and plan in a quieter tone — as in the popover. The e-mail
/// stays out: the face has no room for it, and the widget's model picker already names the login.
private struct MetricHeader: View {
    let metric: FlatMetric
    var body: some View {
        HStack(spacing: 6) {
            BrandMark(iconName: metric.iconName, size: 14)
            Text(metric.label).font(.system(size: 13)).foregroundStyle(Tok.secondary).lineLimit(1)
                .minimumScaleFactor(0.8)
            if let plan = metric.plan {
                Text(plan).font(.system(size: 13)).foregroundStyle(Tok.tertiary).lineLimit(1).fixedSize()
            }
            if metric.metric.isWeekly { Pill(windowPill(metric.metric)) }
        }
        .layoutPriority(1)
    }
}

private struct IconText: View {
    let symbol: String
    let text: String?
    var size: CGFloat
    var body: some View {
        if let text {
            HStack(spacing: 3) {
                Image(systemName: symbol).font(.system(size: size * 0.92)).imageScale(.small)
                Text(text).font(.system(size: size)).monospacedDigit()
            }
            .lineLimit(1)
            .fixedSize()   // never truncate the reset text ("2s 51d") — keep it whole
        }
    }
}

// MARK: - Small (158×158)

/// The Medium language on a square: the face washed from the left by the 5-hour remaining
/// percent, the number under the header with the reset clock and countdown beside it, and the
/// weekly capsule along the bottom with its reset row. A long-window-only service (Codex Go's
/// 30d) shows that window as the face with a pill in the header and no capsule.
private struct SmallView: View {
    let metric: FlatMetric
    let now: Date
    private var m: WindowMetric { metric.metric }
    private var weekly: (percent: Int, resetAt: Date?)? {
        guard !m.isWeekly, let w = m.weeklyPercent else { return nil }
        return (w, m.weeklyResetAt)
    }
    // A spent weekly quota locks the model, and a last-known reading isn't live: grey the face
    // either way, so neither can read as usable.
    private var faceColor: Color {
        metric.isStale || weekly?.percent == 0 ? Tok.passive : statusColor(m.percent, tone: m.isWeekly ? m.tone : nil)
    }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                FaceWash(color: faceColor, percent: m.percent, width: geo.size.width)
                VStack(alignment: .leading, spacing: 0) {
                    MetricHeader(metric: metric)
                    if metric.unavailable {
                        // Live source unreachable too long → an actionable "couldn't fetch" state (no number).
                        Spacer(minLength: 0)
                        Text(String(localized: "widget.unavailable.title"))
                            .font(.system(size: 15, weight: .medium)).foregroundStyle(Tok.secondary).lineLimit(1)
                        Text(String(format: String(localized: "widget.unavailable.app"), metric.providerName))
                            .font(.system(size: 12)).foregroundStyle(Tok.tertiary)
                            .lineLimit(2).fixedSize(horizontal: false, vertical: true).padding(.top, 3)
                        Spacer(minLength: 0)
                        Rectangle().fill(Tok.track).frame(height: 0.5)
                        Text(String(localized: "widget.unavailable.action"))
                            .font(.system(size: 12, weight: .medium)).foregroundStyle(Tok.primary).padding(.top, 8)
                    } else {
                        Group {
                            Spacer(minLength: 0)
                            HStack(alignment: .top, spacing: 8) {
                                BigPercent(m.percent, size: 40, color: faceColor)
                                Spacer(minLength: 0)
                                ResetColumn(resetAt: m.resetAt, now: now, fallback: windowFallback(m), compact: true)
                            }
                            Spacer(minLength: 0)
                            if let weekly {
                                WeeklyBar(percent: weekly.percent, resetAt: weekly.resetAt, now: now,
                                          tone: m.tone, note: m.note,
                                          height: 18, compact: true, passive: metric.isStale)
                            } else if m.isWeekly, m.tone == .red, !metric.isStale, let note = m.note,
                                      WeeklyBar.textWidth(note) <= geo.size.width - 32 {
                                Text(note).font(.system(size: 10.5, weight: .semibold))
                                    .foregroundStyle(faceColor).lineLimit(1)
                            }
                        }
                        .opacity(metric.isStale ? 0.55 : 1)
                    }
                }
                // Pinned to the face's width so an overlong row can't widen the column and push the
                // capsule and the reset info past the edge.
                .frame(width: geo.size.width - 32, alignment: .leading)
                .padding(16)
            }
        }
        // Unavailable → open the provider's app; stale → refresh in the host (Claude/Codex have no
        // app to open). Both go through the same `mimir://open` scheme; the host routes by provider.
        .widgetURL(metric.unavailable || metric.isStale ? widgetOpenURL(metric.providerName) : nil)
    }
}

// MARK: - Shared face pieces

/// A lost login or a spent window: no gauge, no bar. The login's words in place of the numbers,
/// or how long until the spent window refills and the day and hour it does.
private struct PlainFace: View {
    let metric: FlatMetric
    let now: Date
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            MetricHeader(metric: metric)
            Spacer(minLength: 0)
            if let note = metric.loginNote {
                // On the spent face's title line, in its size: the hidden title and reset row hold that place.
                ZStack(alignment: .topLeading) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("0").font(.system(size: 11, weight: .semibold)); IconText(symbol: "clock", text: "0", size: 11)
                    }.hidden()
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Image(systemName: "person.crop.circle.badge.exclamationmark")
                            .font(.system(size: 11 * 0.92)).imageScale(.small)
                        // A word joiner keeps "/login" whole: a line may otherwise break right after its slash.
                        Text(note.replacingOccurrences(of: "/", with: "/\u{2060}"))
                            .font(.system(size: 11)).lineLimit(3).fixedSize(horizontal: false, vertical: true)
                    }
                }
                .foregroundStyle(Tok.secondary)
            } else if let at = metric.spentAt(now) {
                // The reset row's own icons and size, in the spent colour: this window is out until then.
                let m = metric.metric
                let long = m.isWeekly || SpentFace.longIsSpent(m.weeklyPercent.map { ($0, m.weeklyResetAt) }, now: now)
                VStack(alignment: .leading, spacing: 4) {
                    // Which window is out: the countdown alone doesn't say whether it's the five hours or the week.
                    Text(SpentFace.title(long: long, days: m.isWeekly ? quotaWindowDays(m.windowSeconds) : nil))
                        .font(.system(size: 11, weight: .semibold))
                    // Side by side, as the capsule's reset row lays them out.
                    HStack(spacing: 10) {
                        IconText(symbol: "gauge.with.needle",
                                 text: SpentFace.countdown(at.timeIntervalSince(now),
                                                           dayUnit: String(localized: "duration.unit.day")),
                                 size: 11)
                        IconText(symbol: "clock", text: SpentFace.moment(at), size: 11)
                    }
                }
                .foregroundStyle(statusColor(0))
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        // A lost login opens its login in a terminal; a frozen reading goes to the host, which refreshes.
        .widgetURL(metric.loginNote != nil ? widgetOpenURL(metric.providerName, login: true)
                   : metric.isStale ? widgetOpenURL(metric.providerName) : nil)
    }
}

/// The face wash: a light tint spanning that share of the width, edge to edge (the widget's own
/// mask rounds the corners). Solid at 0.22 went muddy against the face's grey.
private struct FaceWash: View {
    let color: Color
    let percent: Int
    let width: CGFloat
    var body: some View {
        Rectangle().fill(color.opacity(0.12))
            .frame(width: width * CGFloat(clampPct(percent)) / 100)
    }
}

/// Large digits with a smaller "%" sign, lifted so their cap top meets the top of an 11pt line
/// beside them and their baseline the second line's — the number spans clock-to-countdown.
/// Display caps at 99: a third digit overruns the Small row, and nobody acts differently on 100
/// versus 99. The data, the bar, and the notifications keep the real value.
private struct BigPercent: View {
    let percent: Int
    let size: CGFloat
    let color: Color
    init(_ percent: Int, size: CGFloat, color: Color) { self.percent = percent; self.size = size; self.color = color }
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 1) {
            Text("\(min(99, percent))").font(.system(size: size, weight: .light)).tracking(-0.5).monospacedDigit()
            Text("%").font(.system(size: size * 0.55, weight: .light))
        }
        .foregroundStyle(color)
        .fixedSize()
        .layoutPriority(1)
        .frame(height: 30, alignment: .top)
        .offset(y: -7)
    }
}

/// Reset clock over countdown, trailing-aligned.
private struct ResetColumn: View {
    let resetAt: Date?
    let now: Date
    let fallback: TimeInterval
    var compact = false
    var body: some View {
        // The clock line keeps its place before a session has started (no reset time yet), so the
        // countdown sits on the same line on every face.
        let clock = Reset.clock(resetAt, now: now, weekday: !compact)
        return VStack(alignment: .trailing, spacing: 4) {
            IconText(symbol: "clock", text: clock ?? "00:00", size: 11)
                .foregroundStyle(Tok.tertiary)
                .opacity(clock == nil ? 0 : 1)
            IconText(symbol: "gauge.with.needle",
                     text: Reset.remaining(resetAt, now: now, fallbackWindow: fallback), size: 11)
                .foregroundStyle(Tok.tertiary)
        }
    }
}

/// The weekly capsule, drawn like the popover's: track + fill, and the percent always at the left
/// end, white where it sits over the fill and in label colour where a narrow fill ends under it
/// (in the vibrant/accented modes, which flatten every colour to white, the part over the fill is
/// punched out instead). Font and inset scale with the bar as the popover's 10.5pt on 18pt; the
/// reset row sits underneath.
private struct WeeklyBar: View {
    @Environment(\.widgetRenderingMode) private var renderingMode
    let percent: Int
    let resetAt: Date?
    let now: Date
    var tone: QuotaTone? = nil
    var note: String? = nil
    var height: CGFloat = 22
    var compact = false
    /// Grey instead of the status colour: the reading is last-known, not live.
    var passive = false
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            GeometryReader { geo in
                let barW = max(height, geo.size.width * CGFloat(clampPct(percent)) / 100)
                let fontSize = height * 10.5 / 18
                let inset = height / 2
                let text = "\(clampPct(percent))%"
                let label = Text(text).font(.system(size: fontSize, weight: .semibold).monospacedDigit())
                let numberEnd = inset + Self.textWidth(text, size: fontSize)
                let noteWidth = note.map { Self.textWidth($0) }
                let trackX = noteWidth.map { geo.size.width - 8 - $0 } ?? 0
                let fillX = noteWidth.map { barW - 8 - $0 } ?? 0
                let noteOnTrack = tone == .red && !passive && noteWidth != nil
                    && trackX >= max(barW + 6, numberEnd + 6)
                let noteOnFill = tone == .red && !passive && !noteOnTrack && noteWidth != nil
                    && fillX >= numberEnd + 6
                ZStack(alignment: .leading) {
                    Capsule().fill(Tok.track)
                    // The part of the label past a narrow fill's end, in label colour.
                    label.foregroundStyle(Tok.primary).fixedSize().padding(.leading, inset)
                        .mask(alignment: .leading) {
                            HStack(spacing: 0) { Color.clear.frame(width: barW); Rectangle() }
                        }
                    ZStack(alignment: .leading) {
                        Capsule().fill(passive ? Tok.passive : statusColor(percent, tone: tone))
                        // Full colour: painted white, which reads on every status colour. The
                        // vibrant/accented modes flatten colours to white, so there the label is
                        // punched out instead (a hole shows the track); the hole is too pale to
                        // read over a light face, hence not used in full colour.
                        if renderingMode == .fullColor {
                            label.foregroundStyle(.white.opacity(0.92)).fixedSize().padding(.leading, inset)
                        } else {
                            label.fixedSize().padding(.leading, inset).blendMode(.destinationOut)
                        }
                    }
                    .frame(width: barW, alignment: .leading)
                    .clipped()
                    .compositingGroup()
                    if let note, noteOnTrack || noteOnFill {
                        Text(note).font(.system(size: 10.5, weight: .semibold)).monospacedDigit()
                            .foregroundStyle(noteOnFill ? Color.white.opacity(0.92) : statusColor(0))
                            .lineLimit(1).fixedSize().offset(x: noteOnFill ? fillX : trackX)
                    }
                }
                .clipShape(Capsule())
            }
            .frame(height: height)
            HStack(spacing: compact ? 8 : 10) {
                IconText(symbol: "gauge.with.needle",
                         text: Reset.remaining(resetAt, now: now, fallbackWindow: weeklyWindow), size: 11)
                IconText(symbol: "clock", text: Reset.clock(resetAt, now: now, compact: compact), size: 11)
            }
            .foregroundStyle(Tok.tertiary)
            .padding(.horizontal, compact ? 2 : 6)
        }
    }

    static func textWidth(_ text: String, size: CGFloat = 10.5) -> CGFloat {
        let font = NSFont.monospacedDigitSystemFont(ofSize: size, weight: .semibold)
        return ceil((text as NSString).size(withAttributes: [.font: font]).width)
    }
}

// MARK: - Medium (338×158)

/// One model, both windows, the widget itself as the gauge: the 5-hour remaining percent is a tint
/// that fills that share of the whole face from the left; its number and reset info sit fixed at
/// the top right. The weekly quota is a capsule bar below with its percent riding the fill and its
/// reset row underneath. No inner card — the face IS the session gauge. A service whose only
/// window is the long one (Codex) shows that window as the face, with no bar.
private struct MediumView: View {
    let metric: FlatMetric
    let now: Date
    private var m: WindowMetric { metric.metric }
    private var weekly: (percent: Int, resetAt: Date?)? {
        guard !m.isWeekly, let w = m.weeklyPercent else { return nil }
        return (w, m.weeklyResetAt)
    }
    // A spent weekly quota locks the model, and a last-known reading isn't live: grey the face
    // either way, so neither can read as usable.
    private var faceColor: Color {
        metric.isStale || weekly?.percent == 0 ? Tok.passive : statusColor(m.percent, tone: m.isWeekly ? m.tone : nil)
    }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                FaceWash(color: faceColor, percent: m.percent, width: geo.size.width)

                // Header and the top-right block share one row so the clock line's top sits on the
                // header's top; the number centres on the two info lines beside it.
                HStack(alignment: .top, spacing: 8) {
                    // The face is the session by default; when a long window has taken its place
                    // (Codex Go's 30d), the header says so — otherwise the 5s needs no label.
                    MetricHeader(metric: metric)
                    Spacer(minLength: 8)
                    if !metric.unavailable {
                        HStack(alignment: .top, spacing: 10) {
                            ResetColumn(resetAt: m.resetAt, now: now, fallback: windowFallback(m))
                            BigPercent(m.percent, size: 40, color: faceColor)
                        }
                        .opacity(metric.isStale ? 0.55 : 1)
                    }
                }
                .padding(16)

                if metric.unavailable {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(String(localized: "widget.unavailable.title"))
                            .font(.system(size: 15, weight: .medium)).foregroundStyle(Tok.secondary).lineLimit(1)
                        Text(String(format: String(localized: "widget.unavailable.app"), metric.providerName))
                            .font(.system(size: 12)).foregroundStyle(Tok.tertiary).lineLimit(1)
                        Text(String(localized: "widget.unavailable.action"))
                            .font(.system(size: 12, weight: .medium)).foregroundStyle(Tok.primary).padding(.top, 8)
                    }
                    .padding(16).padding(.top, 34)
                } else if let weekly {
                    VStack(spacing: 8) {
                        if !m.chips.isEmpty {
                            HStack(spacing: 6) {
                                ForEach(Array(m.chips.enumerated()), id: \.offset) { _, chip in
                                    ChipView(chip: chip, now: now, passive: metric.isStale)
                                }
                            }
                        }
                        WeeklyBar(percent: weekly.percent, resetAt: weekly.resetAt, now: now,
                                  tone: m.tone, note: m.note,
                                  height: 22, passive: metric.isStale)
                    }
                        .padding(.horizontal, 16)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                        .padding(.bottom, 12)
                        .opacity(metric.isStale ? 0.55 : 1)
                } else if m.isWeekly, m.tone == .red, !metric.isStale, let note = m.note,
                          WeeklyBar.textWidth(note) <= geo.size.width - 32 {
                    Text(note).font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(faceColor).lineLimit(1)
                        .padding(.horizontal, 16).padding(.bottom, 16)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                }
            }
        }
        .widgetURL(metric.unavailable || metric.isStale ? widgetOpenURL(metric.providerName) : nil)
    }
}

/// A model's own cap under the face, as the popover shows it: what's left, the model and its
/// window, the countdown — coloured by its pace.
private struct ChipView: View {
    let chip: ModelChip
    let now: Date
    var passive = false
    var body: some View {
        HStack(spacing: 5) {
            Text("\(clampPct(chip.percent))%").monospacedDigit()
                .padding(.horizontal, 4).padding(.vertical, 1)
                .background(Capsule().fill(Color.primary.opacity(0.10)))
            Text(chip.name).lineLimit(1)
            Spacer(minLength: 4)
            Text(Reset.remaining(chip.resetAt, now: now, fallbackWindow: weeklyWindow) ?? "—")
                .monospacedDigit().fixedSize()
        }
        .font(.system(size: 10, weight: .medium))
        .foregroundStyle(passive ? Tok.passive : statusColor(chip.percent, tone: chip.tone))
        .padding(.horizontal, 6).padding(.vertical, 3)
        .frame(maxWidth: .infinity)
        .background(Capsule().fill(Color.primary.opacity(0.07)))
    }
}

private struct EmptyStateView: View {
    var message = String(localized: "widget.empty")
    var body: some View {
        VStack(spacing: 6) {
            Text("mimir").font(.system(size: 12, weight: .medium)).foregroundStyle(Tok.brand)
            Text(message).font(.system(size: 11)).foregroundStyle(Tok.tertiary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }
}
