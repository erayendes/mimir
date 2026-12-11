import AppKit
import SwiftUI

/// The window a stable update opens once: this version's changelog entry and a way to support Mimir.
/// The entry is copied into the bundle at build time (see `script/release.sh`), one file per language.
enum WhatsNew {
    struct Section: Equatable {
        var title: String?
        var items: [String]
    }

    /// `#### ` starts a section; every other non-empty line is an item of it.
    static func parse(_ markdown: String) -> [Section] {
        var sections: [Section] = []
        for raw in markdown.split(whereSeparator: \.isNewline) {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty { continue }
            if line.hasPrefix("#### ") {
                sections.append(Section(title: String(line.dropFirst(5)), items: []))
                continue
            }
            if sections.isEmpty { sections.append(Section(title: nil, items: [])) }
            sections[sections.count - 1].items.append(line.hasPrefix("- ") ? String(line.dropFirst(2)) : line)
        }
        return sections.filter { !$0.items.isEmpty }
    }

    /// Empty on a beta or a local build: the bundle carries no entry for those.
    static var sections: [Section] {
        Bundle.main.url(forResource: "WhatsNew", withExtension: "md")
            .flatMap { try? String(contentsOf: $0, encoding: .utf8) }
            .map(parse) ?? []
    }

    /// True when a stable version runs for the first time over another version.
    /// `previous` is the last launch's "version (build)"; nil on a first install.
    static func isDue(previous: String?, version: String) -> Bool {
        guard let previous, !version.contains("-") else { return false }
        return !previous.hasPrefix(version + " (")
    }
}

struct WhatsNewView: View {
    let version: String
    let sections: [WhatsNew.Section]
    let support: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 14) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .frame(width: 56, height: 56)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(localized: "What's New in Mimir"))
                        .font(.title2.weight(.semibold))
                    Text("\(String(localized: "Version")) \(version)")
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 18)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(Array(sections.enumerated()), id: \.offset) { _, section in
                        if let title = section.title {
                            Text(title)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .padding(.top, 6)
                        }
                        ForEach(Array(section.items.enumerated()), id: \.offset) { _, item in
                            Text((try? AttributedString(markdown: item)) ?? AttributedString(item))
                                .fixedSize(horizontal: false, vertical: true)
                                .padding(.leading, 10)
                                .overlay(alignment: .leading) {
                                    Rectangle().fill(Color.primary.opacity(0.2)).frame(width: 2)
                                }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
                .padding(.vertical, 14)
            }
            Divider()
            HStack {
                Spacer()
                Button(action: support) {
                    Label(String(localized: "Support Mimir"), systemImage: "heart")
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
        }
        .frame(width: 480, height: 420)
    }
}
