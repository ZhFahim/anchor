import AppIntents
import SwiftUI
import WidgetKit

struct NoteEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot?
    /// Null until a note is picked; a picked note may be gone since.
    let noteId: String?
}

struct NoteProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> NoteEntry {
        NoteEntry(date: .now, snapshot: .sample, noteId: WidgetSnapshot.sample.notes.first?.id)
    }

    func snapshot(for configuration: NoteConfiguration, in context: Context) async -> NoteEntry {
        entry(configuration, snapshot: .current(isPreview: context.isPreview))
    }

    func timeline(for configuration: NoteConfiguration, in context: Context) async -> Timeline<NoteEntry> {
        Timeline(entries: [entry(configuration, snapshot: .current())], policy: .never)
    }

    /// A new widget shows the first note, pinned ones first, until one is picked.
    private func entry(_ configuration: NoteConfiguration, snapshot: WidgetSnapshot?) -> NoteEntry {
        NoteEntry(date: .now, snapshot: snapshot, noteId: configuration.note?.id ?? snapshot?.notes.first?.id)
    }
}

struct NoteWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: WidgetKind.note, intent: NoteConfiguration.self, provider: NoteProvider()) { entry in
            NoteWidgetView(entry: entry)
        }
        .configurationDisplayName("widgetNoteName")
        .description("widgetNoteDescription")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular, .accessoryCircular])
        .contentMarginsDisabled()
    }
}

struct NoteWidgetView: View {
    let entry: NoteEntry
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme
    @Environment(\.widgetRenderingMode) private var mode

    private var note: WidgetNote? { entry.snapshot?.note(entry.noteId) }

    var body: some View {
        let style = WidgetStyle(scheme: scheme, mode: mode)
        Group {
            switch family {
            case .accessoryRectangular: rectangular
            case .accessoryCircular: circular
            default: home(style)
            }
        }
        .widgetTextSize()
        .containerBackground(for: .widget) {
            if family == .accessoryRectangular || family == .accessoryCircular {
                Color.clear
            } else if let note {
                style.note(note.palette).bg
            } else {
                style.page
            }
        }
    }

    @ViewBuilder
    private func home(_ style: WidgetStyle) -> some View {
        if entry.snapshot?.signedIn != true {
            SignedOutView(isLoaded: entry.snapshot != nil, style: style)
        } else if let note {
            NoteBody(note: note, family: family, style: style)
                .padding(16)
                .widgetURL(WidgetLink.note(note.id))
        } else if entry.noteId != nil {
            MessageView(icon: .trash, title: L.text("widgetNoteGone"), text: L.text("widgetPickAnotherIos"), style: style)
                .padding(16)
        } else {
            MessageView(
                icon: .notebookPen,
                title: L.text("widgetEmpty"),
                text: nil,
                action: (L.text("noteNew"), WidgetLink.newNote()),
                style: style
            )
            .padding(16)
        }
    }

    @ViewBuilder
    private var rectangular: some View {
        if let note {
            VStack(alignment: .leading, spacing: 0) {
                Text(note.name)
                    .font(.system(size: 15, weight: .bold))
                    .widgetAccentable()
                ForEach(Array(lockLines(note).enumerated()), id: \.offset) { _, line in
                    line
                        .font(.system(size: 15))
                        .foregroundStyle(.secondary)
                }
            }
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
            .widgetURL(WidgetLink.note(note.id))
        } else {
            Text(
                entry.snapshot == nil ? L.text("widgetNotLoaded")
                    : entry.snapshot?.signedIn != true ? L.text("widgetSignedOut")
                    : entry.noteId != nil ? L.text("widgetNoteGone") : L.text("widgetEmpty")
            )
                .font(.system(size: 15, weight: .semibold))
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// Open items get a drawn box; VoiceOver reads only the words.
    private func lockLines(_ note: WidgetNote) -> [Text] {
        note.bodyLines
            .filter { $0.kind != .folded && !($0.kind == .check && $0.isDone) && !$0.text.isEmpty }
            .prefix(2)
            .map { $0.kind == .check ? Text("\u{25A2} ").accessibilityLabel("") + Text($0.text) : Text($0.text) }
    }

    @ViewBuilder
    private var circular: some View {
        if let note, note.open + note.checked > 0 {
            Gauge(value: Double(note.checked), in: 0...Double(note.open + note.checked)) {
                IconView(icon: .listChecks, size: 12)
            } currentValueLabel: {
                Text("\(note.open)")
            }
            .gaugeStyle(.accessoryCircularCapacity)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(note.name)
            .accessibilityValue(L.text("widgetItemsLeft", "\(note.open)"))
            .widgetURL(WidgetLink.note(note.id))
        } else {
            ZStack {
                AccessoryWidgetBackground()
                IconView(icon: .squarePen, size: 26)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(note?.name ?? L.text("noteNew"))
            .widgetURL(note.map { WidgetLink.note($0.id) } ?? WidgetLink.newNote())
        }
    }
}

/// The note on the Home Screen: its title, then its items or words.
struct NoteBody: View {
    let note: WidgetNote
    let family: WidgetFamily
    let style: WidgetStyle

    private var muted: Color { style.noteMuted(note.palette) }

    private var rowCount: Int {
        switch family {
        case .systemSmall: 4
        case .systemMedium: 4
        default: 10
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            titleRow
                .padding(.bottom, 5)
            if note.hasChecklist {
                rows
            } else {
                words
            }
            Spacer(minLength: 0)
            if family == .systemLarge && note.hasChecklist {
                footer
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var titleRow: some View {
        HStack(spacing: 6) {
            Text(note.name)
                .font(.anchor(16, weight: 650))
                .tracking(-0.25)
                .foregroundStyle(style.text)
                .lineLimit(1)
            Spacer(minLength: 0)
            if !note.canEdit {
                HStack(spacing: 4) {
                    IconView(icon: .eye, size: 12, lineWidth: 2.3)
                    if family != .systemSmall {
                        Text(L.text("widgetViewOnly")).font(.anchor(11.5, weight: 600))
                    }
                }
                .foregroundStyle(muted)
                .padding(.horizontal, 8)
                .frame(height: 22)
                .background(Capsule().fill(style.noteSurface(note.palette)))
            } else if note.hasChecklist && family != .systemLarge {
                Text(family == .systemSmall ? "\(note.open)" : L.text("widgetItemsLeft", "\(note.open)"))
                    .font(.anchor(13, weight: 650))
                    .foregroundStyle(muted)
                    .accessibilityLabel(L.text("widgetItemsLeft", "\(note.open)"))
            } else if note.pinned {
                IconView(icon: .pin, size: 14, lineWidth: 2.2)
                    .foregroundStyle(muted)
            }
        }
        .frame(height: 22)
    }

    /// Items in the note's order; checked items at the end are folded.
    @ViewBuilder
    private var rows: some View {
        let lines = Array(note.bodyLines.filter { $0.kind != .folded && !$0.text.isEmpty }.prefix(family == .systemMedium ? 8 : rowCount))
        if family == .systemMedium && lines.allSatisfy({ $0.kind == .check }) && lines.count > 4 {
            HStack(alignment: .top, spacing: 14) {
                column(Array(lines.prefix(4)))
                column(Array(lines.dropFirst(4)))
            }
        } else {
            column(Array(lines.prefix(rowCount)))
        }
    }

    private func column(_ lines: [WidgetLine]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                if line.kind == .check {
                    CheckRow(note: note, line: line, style: style, isSmall: family == .systemSmall)
                } else {
                    lineText(line)
                        .font(.anchor(14, weight: line.kind == .heading ? 650 : 400))
                        .foregroundStyle(style.text)
                        .lineLimit(1)
                        .frame(height: family == .systemSmall ? 24 : 25)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// A note without a checklist, as one text that ends where it no longer fits.
    private var words: some View {
        let lines = note.bodyLines.filter { !$0.text.isEmpty }
        let text = lines.enumerated().reduce(Text("")) { text, item in
            let (at, line) = item
            let gap = at == 0 ? Text("") : Text("\n")
            return text + gap + lineText(line).font(.anchor(14, weight: line.kind == .heading ? 650 : 400))
        }
        return text
            .lineSpacing(3)
            .foregroundStyle(style.text)
            .lineLimit(family == .systemLarge ? 13 : 4)
    }

    private func lineText(_ line: WidgetLine) -> Text {
        switch line.kind {
        case .bullet: Text("• ").accessibilityLabel("") + Text(line.text)
        case .number: Text("\(line.marker ?? "") ") + Text(line.text)
        case .quote, .code: Text(line.text).foregroundColor(muted)
        default: Text(line.text)
        }
    }

    private var footer: some View {
        let folded = note.lines.filter { $0.kind == .folded }.reduce(0) { $0 + $1.count }
        return HStack(spacing: 6) {
            if folded > 0 {
                IconView(icon: .checkCheck, size: 14, lineWidth: 2.2)
                Text(L.text("widgetItemsChecked", "\(folded)"))
                    .font(.anchor(12.5, weight: 550))
            }
            Spacer(minLength: 0)
            if note.canEdit {
                Link(destination: WidgetLink.addItem(note.id)) {
                    PlusButton(size: 30, style: style)
                }
                .accessibilityLabel(L.text("widgetAddItem"))
            }
        }
        .foregroundStyle(muted)
        .frame(height: 30)
    }
}

/// A checklist item that ticks right on the Home Screen.
struct CheckRow: View {
    let note: WidgetNote
    let line: WidgetLine
    let style: WidgetStyle
    let isSmall: Bool

    var body: some View {
        if note.canEdit, let index = line.index {
            Button(intent: TickItemIntent(noteId: note.id, index: index, text: line.text, isDone: !line.isDone)) {
                row
            }
            .buttonStyle(.plain)
        } else {
            row
        }
    }

    private var row: some View {
        HStack(spacing: 9) {
            CheckBox(isDone: line.isDone, size: 17, edge: style.noteMuted(note.palette), style: style)
                .opacity(note.canEdit ? 1 : 0.45)
            Text(line.text)
                .font(.anchor(14))
                .strikethrough(line.isDone, color: style.noteMuted(note.palette))
                .foregroundStyle(line.isDone ? style.noteMuted(note.palette) : style.text)
                .lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(.leading, CGFloat(min(line.level, 3)) * 14)
        .frame(height: isSmall ? 24 : 25)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityValue(line.isDone ? L.text("widgetChecked") : L.text("widgetNotChecked"))
        .accessibilityAddTraits(note.canEdit ? .isButton : [])
    }
}
