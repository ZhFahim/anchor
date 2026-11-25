import Foundation
import WidgetKit

/// What the app writes for the widgets, as
/// lib/features/home_widget/domain/widget_snapshot.dart builds it.
struct WidgetSnapshot: Decodable {
    var version: Int
    var signedIn: Bool
    var notes: [WidgetNote]
    var tags: [WidgetTag]
    var reminders: [WidgetReminder]

    static let signedOut = WidgetSnapshot(version: 1, signedIn: false, notes: [], tags: [], reminders: [])

    func note(_ id: String?) -> WidgetNote? {
        notes.first { $0.id == id }
    }

    func tag(_ id: String?) -> WidgetTag? {
        tags.first { $0.id == id }
    }
}

struct WidgetNote: Decodable, Identifiable, Hashable {
    let id: String
    let title: String
    let palette: String
    let pinned: Bool
    let canEdit: Bool
    let reminder: Bool
    let tagIds: [String]
    var open: Int
    var checked: Int
    let more: Bool
    var lines: [WidgetLine]

    /// The title, or the first line of a note without one when that line is words, not a checklist item.
    var name: String {
        if !title.isEmpty { return title }
        return nameLine.map { lines[$0].text } ?? L.text("noteUntitled")
    }

    var hasChecklist: Bool {
        lines.contains { $0.kind == .check || $0.kind == .folded }
    }

    /// Lines under the name: a note without a title already shows its first.
    var bodyLines: [WidgetLine] {
        guard let first = nameLine else { return lines }
        return Array(lines[lines.index(after: first)...])
    }

    private var nameLine: Int? {
        guard title.isEmpty, let first = lines.firstIndex(where: { $0.kind != .folded && !$0.text.isEmpty }) else { return nil }
        return lines[first].kind == .check ? nil : first
    }
}

struct WidgetLine: Decodable, Hashable {
    enum Kind: String {
        case text, heading, quote, code, bullet, number, check, folded
    }

    var kind: Kind
    var text: String
    var isDone: Bool
    /// The item's line in the note, for ticks.
    var index: Int?
    var level: Int
    /// How many checked items a folded line stands for.
    var count: Int
    var marker: String?

    private enum CodingKeys: String, CodingKey {
        case kind = "k", text = "t", isDone = "d", index = "i", level = "l", count = "n", marker = "m"
    }

    init(kind: Kind, text: String = "", isDone: Bool = false, index: Int? = nil, level: Int = 0, count: Int = 0, marker: String? = nil) {
        self.kind = kind
        self.text = text
        self.isDone = isDone
        self.index = index
        self.level = level
        self.count = count
        self.marker = marker
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        kind = Kind(rawValue: try values.decode(String.self, forKey: .kind)) ?? .text
        text = try values.decodeIfPresent(String.self, forKey: .text) ?? ""
        isDone = try values.decodeIfPresent(Bool.self, forKey: .isDone) ?? false
        index = try values.decodeIfPresent(Int.self, forKey: .index)
        level = try values.decodeIfPresent(Int.self, forKey: .level) ?? 0
        count = try values.decodeIfPresent(Int.self, forKey: .count) ?? 0
        marker = try values.decodeIfPresent(String.self, forKey: .marker)
    }
}

struct WidgetTag: Decodable, Hashable {
    let id: String
    let name: String
}

struct WidgetReminder: Decodable, Hashable {
    let noteId: String
    /// Milliseconds since 1970.
    let at: Double
    let repeats: Bool

    var date: Date { Date(timeIntervalSince1970: at / 1000) }
}

/// The App Group folder the app shares with the widgets.
enum WidgetFolder {
    /// Also in AppDelegate.swift and the entitlements files.
    static let appGroup = "group.com.zhfahim.anchor"

    static var root: URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: appGroup)?
            .appendingPathComponent("widgets", isDirectory: true)
    }

    private static var actions: URL? {
        root?.appendingPathComponent("actions", isDirectory: true)
    }

    /// The app's snapshot with the ticks it hasn't applied yet laid over it.
    static func read() -> WidgetSnapshot? {
        guard let root,
              let data = try? Data(contentsOf: root.appendingPathComponent("snapshot.json")),
              var snapshot = try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
        else { return nil }
        for tick in pendingTicks() {
            snapshot.show(tick)
        }
        return snapshot
    }

    /// Saves a tick for the app to apply. read() lays it over the snapshot, which the extension never rewrites.
    static func saveTick(noteId: String, index: Int, text: String, isDone: Bool) {
        guard let actions else { return }
        try? FileManager.default.createDirectory(at: actions, withIntermediateDirectories: true)
        let action: [String: Any] = ["type": "check", "noteId": noteId, "index": index, "text": text, "done": isDone]
        let name = "\(Int(Date().timeIntervalSince1970 * 1000))-\(UUID().uuidString.prefix(8)).json"
        if let data = try? JSONSerialization.data(withJSONObject: action) {
            try? data.write(to: actions.appendingPathComponent(name), options: .atomic)
        }
    }

    /// Oldest first, as the app applies them.
    private static func pendingTicks() -> [PendingTick] {
        guard let actions,
              let names = try? FileManager.default.contentsOfDirectory(atPath: actions.path)
        else { return [] }
        return names.filter { $0.hasSuffix(".json") }.sorted().compactMap { name in
            guard let data = try? Data(contentsOf: actions.appendingPathComponent(name)) else { return nil }
            return try? JSONDecoder().decode(PendingTick.self, from: data)
        }
    }
}

/// A tick saved in actions/ that the app hasn't applied yet.
struct PendingTick: Decodable {
    let type: String
    let noteId: String
    let index: Int
    let text: String
    let isDone: Bool

    private enum CodingKeys: String, CodingKey {
        case type, noteId, index, text, isDone = "done"
    }
}

extension WidgetSnapshot {
    /// Shows `tick` where its line still holds the item.
    mutating func show(_ tick: PendingTick) {
        guard tick.type == "check",
              let noteAt = notes.firstIndex(where: { $0.id == tick.noteId }),
              let lineAt = notes[noteAt].lines.firstIndex(where: {
                  $0.kind == .check && $0.index == tick.index && $0.text == tick.text
              }),
              notes[noteAt].lines[lineAt].isDone != tick.isDone
        else { return }
        notes[noteAt].lines[lineAt].isDone = tick.isDone
        notes[noteAt].open += tick.isDone ? -1 : 1
        notes[noteAt].checked += tick.isDone ? 1 : -1
    }
}

/// `anchorwidget://` links the app opens; see lib/features/home_widget/domain/widget_links.dart.
enum WidgetLink {
    static let open = url(host: "open")

    static func note(_ id: String) -> URL { url(host: "note", path: id) }

    static func addItem(_ id: String) -> URL { url(host: "note", path: id, query: ["add": "item"]) }

    /// A note from a widget showing one tag starts with that tag.
    static func newNote(start: String? = nil, tag: String? = nil) -> URL {
        url(host: "note", path: "new", query: ["start": start, "tag": tag].compactMapValues { $0 })
    }

    static func tag(_ id: String) -> URL { url(host: "notes", query: ["show": "tag", "tag": id]) }

    /// home_widget passes on only links that carry `homeWidget`.
    private static func url(host: String, path: String? = nil, query: [String: String] = [:]) -> URL {
        var parts = URLComponents()
        parts.scheme = "anchorwidget"
        parts.host = host
        if let path { parts.path = "/\(path)" }
        parts.queryItems = query.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) }
            + [URLQueryItem(name: "homeWidget", value: nil)]
        return parts.url!
    }
}

/// The app's strings, from Localizable.xcstrings.
enum L {
    static func text(_ key: String) -> String {
        NSLocalizedString(key, comment: "")
    }

    static func text(_ key: String, _ value: String) -> String {
        String(format: NSLocalizedString(key, comment: ""), value)
    }
}

/// Kinds also name the widgets the app asks WidgetKit to reload.
enum WidgetKind {
    static let notes = "AnchorNotes"
    static let note = "AnchorNote"
    static let capture = "AnchorCapture"
    static let reminders = "AnchorReminders"
}
