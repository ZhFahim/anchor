import SwiftUI
import WidgetKit

struct RemindersEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot?

    /// Each note's next ring after this entry's moment, soonest first. The
    /// snapshot keeps later rings so the widget moves on as each one passes.
    var upcoming: [(reminder: WidgetReminder, note: WidgetNote)] {
        guard let snapshot else { return [] }
        var seen = Set<String>()
        return snapshot.reminders.compactMap { reminder in
            guard reminder.date > date,
                  seen.insert(reminder.noteId).inserted,
                  let note = snapshot.note(reminder.noteId)
            else { return nil }
            return (reminder, note)
        }
    }
}

struct RemindersProvider: TimelineProvider {
    func placeholder(in context: Context) -> RemindersEntry {
        RemindersEntry(date: .now, snapshot: .sample)
    }

    func getSnapshot(in context: Context, completion: @escaping (RemindersEntry) -> Void) {
        completion(RemindersEntry(date: .now, snapshot: .current(isPreview: context.isPreview)))
    }

    /// A new entry as each reminder rings and at midnight, so the widget
    /// moves on without the app.
    func getTimeline(in context: Context, completion: @escaping (Timeline<RemindersEntry>) -> Void) {
        let snapshot = WidgetSnapshot.current()
        let now = Date()
        let midnight = Calendar.current.startOfDay(for: now.addingTimeInterval(86_400))
        let rings = (snapshot?.reminders ?? []).map(\.date).filter { $0 > now }.prefix(20)
        let moments = Set([now, midnight] + rings.map { $0.addingTimeInterval(1) }).sorted()
        let entries = moments.map { RemindersEntry(date: $0, snapshot: snapshot) }
        completion(Timeline(entries: entries, policy: .after(moments.last!.addingTimeInterval(3600))))
    }
}

struct RemindersWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetKind.reminders, provider: RemindersProvider()) { entry in
            RemindersWidgetView(entry: entry)
        }
        .configurationDisplayName("widgetRemindersName")
        .description("widgetRemindersDescription")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
        .contentMarginsDisabled()
    }
}

struct RemindersWidgetView: View {
    let entry: RemindersEntry
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme
    @Environment(\.widgetRenderingMode) private var mode

    var body: some View {
        let style = WidgetStyle(scheme: scheme, mode: mode)
        let upcoming = entry.upcoming
        Group {
            switch family {
            case .accessoryInline: inline(upcoming.first)
            case .accessoryRectangular: rectangular(upcoming.first)
            case .systemMedium: medium(upcoming, style)
            default: small(upcoming, style)
            }
        }
        .widgetTextSize()
        .containerBackground(for: .widget) {
            if family == .systemSmall, let next = upcoming.first {
                style.note(next.note.palette).bg
            } else if family == .systemSmall || family == .systemMedium {
                style.page
            } else {
                Color.clear
            }
        }
    }

    @ViewBuilder
    private func small(_ upcoming: [(reminder: WidgetReminder, note: WidgetNote)], _ style: WidgetStyle) -> some View {
        if entry.snapshot?.signedIn != true {
            SignedOutView(isLoaded: entry.snapshot != nil, style: style)
        } else if let next = upcoming.first {
            VStack(alignment: .leading, spacing: 0) {
                NextReminder(reminder: next.reminder, note: next.note, now: entry.date, style: style)
                Spacer(minLength: 0)
                if upcoming.count > 1 {
                    Text(L.text("widgetMore", "\(upcoming.count - 1)"))
                        .font(.anchor(12, weight: 550))
                        .foregroundStyle(style.noteMuted(next.note.palette))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .padding(16)
            .widgetURL(WidgetLink.note(next.note.id))
        } else {
            MessageView(icon: .bell, title: L.text("widgetNoReminders"), text: nil, style: style)
                .padding(16)
        }
    }

    @ViewBuilder
    private func medium(_ upcoming: [(reminder: WidgetReminder, note: WidgetNote)], _ style: WidgetStyle) -> some View {
        if entry.snapshot?.signedIn != true {
            SignedOutView(isLoaded: entry.snapshot != nil, style: style)
        } else if let next = upcoming.first {
            HStack(spacing: 7) {
                Link(destination: WidgetLink.note(next.note.id)) {
                    NextReminder(reminder: next.reminder, note: next.note, now: entry.date, style: style)
                        .padding(EdgeInsets(top: 11, leading: 13, bottom: 12, trailing: 13))
                        .frame(width: 150)
                        .frame(maxHeight: .infinity, alignment: .topLeading)
                        .background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(style.cardFill(next.note.palette)))
                        .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).strokeBorder(style.cardEdge(next.note.palette), lineWidth: 1))
                }
                VStack(spacing: 6) {
                    ForEach(Array(upcoming.dropFirst().prefix(3).enumerated()), id: \.offset) { _, item in
                        Link(destination: WidgetLink.note(item.note.id)) {
                            LaterReminder(reminder: item.reminder, note: item.note, now: entry.date, style: style)
                        }
                    }
                    if upcoming.count < 4 {
                        Spacer(minLength: 0)
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .padding(11)
        } else {
            MessageView(icon: .bell, title: L.text("widgetNoReminders"), text: nil, style: style)
                .padding(16)
        }
    }

    @ViewBuilder
    private func rectangular(_ next: (reminder: WidgetReminder, note: WidgetNote)?) -> some View {
        if let next {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 4) {
                    Image(systemName: "bell.fill").font(.system(size: 12, weight: .semibold))
                        .accessibilityHidden(true)
                    Text(ReminderWords.dayAndTime(next.reminder.date, now: entry.date))
                }
                .font(.system(size: 15, weight: .bold))
                .widgetAccentable()
                Text(next.note.name)
                    .font(.system(size: 15, weight: .semibold))
                if let line = next.note.bodyLines.first(where: { !$0.text.isEmpty && $0.kind != .folded }) {
                    Text(line.text)
                        .font(.system(size: 15))
                        .foregroundStyle(.secondary)
                }
            }
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
            .widgetURL(WidgetLink.note(next.note.id))
        } else {
            Text(L.text("widgetNoReminders"))
                .font(.system(size: 15, weight: .semibold))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder
    private func inline(_ next: (reminder: WidgetReminder, note: WidgetNote)?) -> some View {
        if let next {
            Label {
                Text("\(ReminderWords.dayAndTime(next.reminder.date, now: entry.date)) \(next.note.name)")
            } icon: {
                Image(systemName: "bell.fill")
            }
            .widgetURL(WidgetLink.note(next.note.id))
        } else {
            Label(L.text("widgetNoReminders"), systemImage: "bell")
        }
    }
}

/// The next ring: its day and countdown, the time large, then the note.
struct NextReminder: View {
    let reminder: WidgetReminder
    let note: WidgetNote
    let now: Date
    let style: WidgetStyle

    private var day: some View {
        HStack(spacing: 5) {
            IconView(icon: .bellRing, size: 14, lineWidth: 2.2)
            Text(ReminderWords.day(reminder.date, now: now))
        }
    }

    var body: some View {
        let muted = style.noteMuted(note.palette)
        VStack(alignment: .leading, spacing: 0) {
            // The countdown shows only where it fits whole.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 5) {
                    day
                    Spacer(minLength: 4)
                    if reminder.date.timeIntervalSince(now) < 12 * 3600 {
                        Text(reminder.date, style: .relative)
                            .font(.anchor(12.5, weight: 550))
                            .multilineTextAlignment(.trailing)
                    }
                }
                HStack(spacing: 5) {
                    day
                    Spacer(minLength: 0)
                }
            }
            .font(.anchor(12.5, weight: 620))
            .foregroundStyle(muted)
            .lineLimit(1)
            .frame(height: 18)
            Text(ReminderWords.bigTime(reminder.date, size: 32))
                .tracking(-1)
                .foregroundStyle(style.text)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.top, 8)
                .widgetAccentable()
            Text(note.name)
                .font(.anchor(14.5, weight: 620))
                .tracking(-0.1)
                .foregroundStyle(style.text)
                .lineLimit(2)
                .padding(.top, 5)
        }
    }
}

/// A later ring in the list: the note, then when.
struct LaterReminder: View {
    let reminder: WidgetReminder
    let note: WidgetNote
    let now: Date
    let style: WidgetStyle

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(note.name)
                .font(.anchor(13, weight: 620))
                .tracking(-0.1)
                .foregroundStyle(style.text)
            HStack(spacing: 4) {
                if reminder.repeats { IconView(icon: .repeats, size: 11, lineWidth: 2.4) }
                Text("\(ReminderWords.day(reminder.date, now: now)), \(ReminderWords.time(reminder.date))")
            }
            .font(.anchor(11.5, weight: 550))
            .foregroundStyle(style.noteMuted(note.palette))
        }
        .lineLimit(1)
        .padding(.horizontal, 11)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(style.cardFill(note.palette)))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(style.cardEdge(note.palette), lineWidth: 1))
    }
}
