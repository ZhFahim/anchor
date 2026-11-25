import SwiftUI
import WidgetKit

struct NotesEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot?
    let configuration: NotesConfiguration
}

struct NotesProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> NotesEntry {
        NotesEntry(date: .now, snapshot: .sample, configuration: NotesConfiguration())
    }

    func snapshot(for configuration: NotesConfiguration, in context: Context) async -> NotesEntry {
        NotesEntry(date: .now, snapshot: .current(isPreview: context.isPreview), configuration: configuration)
    }

    /// The app reloads the widgets whenever the notes change.
    func timeline(for configuration: NotesConfiguration, in context: Context) async -> Timeline<NotesEntry> {
        Timeline(entries: [NotesEntry(date: .now, snapshot: .current(), configuration: configuration)], policy: .never)
    }
}

struct NotesWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: WidgetKind.notes, intent: NotesConfiguration.self, provider: NotesProvider()) { entry in
            NotesWidgetView(entry: entry)
        }
        .configurationDisplayName("widgetNotesName")
        .description("widgetNotesDescription")
        .supportedFamilies([.systemMedium, .systemLarge])
        .contentMarginsDisabled()
    }
}

struct NotesWidgetView: View {
    let entry: NotesEntry
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme
    @Environment(\.widgetRenderingMode) private var mode

    var body: some View {
        let style = WidgetStyle(scheme: scheme, mode: mode)
        content(style)
            .widgetTextSize()
            .containerBackground(for: .widget) { style.page }
    }

    @ViewBuilder
    private func content(_ style: WidgetStyle) -> some View {
        if let snapshot = entry.snapshot, snapshot.signedIn {
            let notes = shown(snapshot)
            VStack(spacing: 7) {
                header(snapshot, style)
                if notes.isEmpty {
                    let (title, text) = emptyWords
                    MessageView(icon: .notebookPen, title: title, text: text, style: style)
                } else {
                    grid(notes, style)
                }
            }
            .padding(11)
        } else {
            SignedOutView(isLoaded: entry.snapshot != nil, style: style)
        }
    }

    private var emptyWords: (title: String, text: String) {
        switch entry.configuration.show {
        case .all: (L.text("widgetEmpty"), L.text("widgetEmptyHint"))
        case .pinned: (L.text("widgetNoPinned"), L.text("widgetNoPinnedHint"))
        case .tag: (L.text("widgetNoTagged"), L.text("tagEmptyHelp"))
        }
    }

    private func shown(_ snapshot: WidgetSnapshot) -> [WidgetNote] {
        switch entry.configuration.show {
        case .all: return snapshot.notes
        case .pinned: return snapshot.notes.filter(\.pinned)
        case .tag:
            guard let tag = entry.configuration.tag else { return snapshot.notes }
            return snapshot.notes.filter { $0.tagIds.contains(tag.id) }
        }
    }

    private func header(_ snapshot: WidgetSnapshot, _ style: WidgetStyle) -> some View {
        let configuration = entry.configuration
        let tagId = configuration.show == .tag ? configuration.tag.flatMap { snapshot.tag($0.id)?.id } : nil
        let (label, icon, link): (String, AnchorIcon?, URL) = switch configuration.show {
        case .all: (L.text("navNotes"), nil, WidgetLink.open)
        case .pinned: (L.text("groupPinned"), .pin, WidgetLink.open)
        case .tag:
            if let tag = configuration.tag {
                (snapshot.tag(tag.id)?.name ?? tag.name, .hash, WidgetLink.tag(tag.id))
            } else {
                (L.text("navNotes"), nil, WidgetLink.open)
            }
        }
        return HStack(spacing: 6) {
            Link(destination: link) {
                HStack(spacing: 5) {
                    if let icon { IconView(icon: icon, size: 15, lineWidth: 2.3) }
                    Text(label)
                        .font(.anchor(15, weight: 650))
                        .tracking(-0.2)
                        .lineLimit(1)
                }
                .foregroundStyle(style.label)
                .widgetAccentable()
            }
            Spacer(minLength: 0)
            Link(destination: WidgetLink.newNote(tag: tagId)) {
                PlusButton(size: 28, style: style)
            }
            .accessibilityLabel(L.text("noteNew"))
        }
        .frame(height: 28)
        .padding(.leading, 5)
    }

    @ViewBuilder
    private func grid(_ notes: [WidgetNote], _ style: WidgetStyle) -> some View {
        let rows = family == .systemLarge ? 3 : 1
        VStack(spacing: 7) {
            ForEach(0..<rows, id: \.self) { row in
                HStack(spacing: 7) {
                    ForEach(0..<2, id: \.self) { column in
                        let at = row * 2 + column
                        if at < notes.count {
                            NoteCard(note: notes[at], style: style)
                        } else {
                            Color.clear.frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                    }
                }
            }
        }
    }
}

/// A note in its own color: the title, then a few lines or open items.
struct NoteCard: View {
    let note: WidgetNote
    let style: WidgetStyle
    var lineLimit = 3

    var body: some View {
        Link(destination: WidgetLink.note(note.id)) {
            VStack(alignment: .leading, spacing: 3) {
                // A note without a title starts with its lines; one with none, such as a photo, says Untitled.
                if !note.title.isEmpty || previewLines.isEmpty {
                    HStack(spacing: 6) {
                        Text(note.name)
                            .font(.anchor(13.5, weight: 620))
                            .tracking(-0.1)
                            .foregroundStyle(style.text)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                        Group {
                            if note.pinned { IconView(icon: .pin, size: 12, lineWidth: 2.2) }
                            if note.reminder { IconView(icon: .bell, size: 12, lineWidth: 2.2) }
                        }
                        .foregroundStyle(style.noteMuted(note.palette))
                    }
                }
                preview
                    .font(.anchor(12.5))
                    .lineSpacing(2)
                    .foregroundStyle(style.noteMuted(note.palette))
                    .lineLimit(note.title.isEmpty ? lineLimit + 1 : lineLimit)
                Spacer(minLength: 0)
            }
            .padding(EdgeInsets(top: 9, leading: 12, bottom: 9, trailing: 11))
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(style.cardFill(note.palette)))
            .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).strokeBorder(style.cardEdge(note.palette), lineWidth: 1))
        }
    }

    private var previewLines: [WidgetLine] {
        note.lines.filter { $0.kind != .folded && !($0.kind == .check && $0.isDone) && !$0.text.isEmpty }
    }

    /// One text, so the last line that fits ends in an ellipsis.
    private var preview: Text {
        previewLines.enumerated().reduce(Text("")) { text, item in
            let (at, line) = item
            let gap = at == 0 ? Text("") : Text("\n")
            return text + gap + lead(line) + Text(line.text)
        }
    }

    /// The box and the bullet are only drawn: VoiceOver would read the box as "Square".
    private func lead(_ line: WidgetLine) -> Text {
        switch line.kind {
        case .check: Text("\(Image(systemName: "square")) ").font(.system(size: 10.5, weight: .medium)).accessibilityLabel("")
        case .bullet: Text("• ").accessibilityLabel("")
        case .number: Text("\(line.marker ?? "") ")
        default: Text("")
        }
    }
}

/// Signed out, or not loaded: the app hasn't run since it was installed or updated.
struct SignedOutView: View {
    let isLoaded: Bool
    let style: WidgetStyle

    var body: some View {
        MessageView(
            icon: isLoaded ? .logIn : .notebookPen,
            title: isLoaded ? L.text("widgetSignedOut") : L.text("widgetNotLoaded"),
            text: nil,
            action: (L.text("shareOpenApp"), WidgetLink.open),
            style: style
        )
        .padding(16)
    }
}
