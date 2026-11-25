import AppIntents
import WidgetKit

// What the Notes and Note widgets show, as Edit Widget asks it.

enum NotesShow: String, AppEnum {
    case all, pinned, tag

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "widgetShow"
    static var caseDisplayRepresentations: [NotesShow: DisplayRepresentation] = [
        .all: "widgetShowAll",
        .pinned: "widgetShowPinned",
        .tag: "widgetShowTag",
    ]
}

struct TagEntity: AppEntity {
    let id: String
    let name: String

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "widgetTag"
    static var defaultQuery = TagQuery()

    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
}

struct TagQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [TagEntity] {
        tags().filter { identifiers.contains($0.id) }
    }

    func suggestedEntities() async throws -> [TagEntity] { tags() }

    func defaultResult() async -> TagEntity? { tags().first }

    private func tags() -> [TagEntity] {
        (WidgetFolder.read()?.tags ?? []).map { TagEntity(id: $0.id, name: $0.name) }
    }
}

struct NoteEntity: AppEntity {
    let id: String
    let name: String
    let detail: String?

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "widgetNoteName"
    static var defaultQuery = NoteQuery()

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)", subtitle: detail.map { "\($0)" })
    }

    init(id: String, name: String, detail: String?) {
        self.id = id
        self.name = name
        self.detail = detail
    }

    init(_ note: WidgetNote) {
        id = note.id
        name = note.name
        detail = note.bodyLines.first { $0.kind != .folded && !$0.text.isEmpty }?.text
    }
}

/// Pinned notes first, then the rest, as the app lists them.
struct NoteQuery: EntityStringQuery {
    /// A note that is gone keeps its id, so the widget can say so.
    func entities(for identifiers: [String]) async throws -> [NoteEntity] {
        let notes = all()
        return identifiers.map { id in
            notes.first { $0.id == id } ?? NoteEntity(id: id, name: L.text("widgetNoteGone"), detail: nil)
        }
    }

    func entities(matching string: String) async throws -> [NoteEntity] {
        all().filter {
            $0.name.localizedStandardContains(string) || ($0.detail?.localizedStandardContains(string) ?? false)
        }
    }

    func suggestedEntities() async throws -> [NoteEntity] { all() }

    func defaultResult() async -> NoteEntity? { all().first }

    private func all() -> [NoteEntity] {
        (WidgetFolder.read()?.notes ?? []).map(NoteEntity.init)
    }
}

struct NotesConfiguration: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "widgetChooseNotes"

    @Parameter(title: "widgetShow", default: .all)
    var show: NotesShow

    @Parameter(title: "widgetTag")
    var tag: TagEntity?

    static var parameterSummary: some ParameterSummary {
        When(\.$show, .equalTo, .tag) {
            Summary {
                \.$show
                \.$tag
            }
        } otherwise: {
            Summary {
                \.$show
            }
        }
    }
}

struct NoteConfiguration: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "widgetChooseNote"

    @Parameter(title: "widgetNoteName")
    var note: NoteEntity?
}

// Taps that act without opening the app.

/// Ticks or unticks a checklist item; the app applies it when it next runs.
struct TickItemIntent: AppIntent {
    static var title: LocalizedStringResource = "widgetTickItem"
    static var isDiscoverable = false

    @Parameter(title: "widgetNoteName") var noteId: String
    @Parameter(title: "widgetNoteName") var index: Int
    @Parameter(title: "widgetNoteName") var text: String
    @Parameter(title: "widgetNoteName") var isDone: Bool

    init() {}

    init(noteId: String, index: Int, text: String, isDone: Bool) {
        self.noteId = noteId
        self.index = index
        self.text = text
        self.isDone = isDone
    }

    func perform() async throws -> some IntentResult {
        WidgetFolder.saveTick(noteId: noteId, index: index, text: text, isDone: isDone)
        // Other widgets show the same note: a Notes card, the Lock Screen.
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}
