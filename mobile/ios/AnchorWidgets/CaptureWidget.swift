import AppIntents
import SwiftUI
import WidgetKit

struct CaptureEntry: TimelineEntry {
    let date: Date
}

struct CaptureProvider: TimelineProvider {
    func placeholder(in context: Context) -> CaptureEntry { CaptureEntry(date: .now) }

    func getSnapshot(in context: Context, completion: @escaping (CaptureEntry) -> Void) {
        completion(CaptureEntry(date: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CaptureEntry>) -> Void) {
        completion(Timeline(entries: [CaptureEntry(date: .now)], policy: .never))
    }
}

struct CaptureWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetKind.capture, provider: CaptureProvider()) { _ in
            CaptureWidgetView()
        }
        .configurationDisplayName("widgetCaptureName")
        .description("widgetCaptureDescription")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular])
        .contentMarginsDisabled()
    }
}

/// The four ways to start: a note, a checklist, a photo, a recording.
enum CaptureStart: CaseIterable {
    case note, checklist, photo, voice

    var icon: AnchorIcon {
        switch self {
        case .note: .squarePen
        case .checklist: .listChecks
        case .photo: .camera
        case .voice: .mic
        }
    }

    var label: String {
        switch self {
        case .note: L.text("widgetCaptureNote")
        case .checklist: L.text("lineChecklist")
        case .photo: L.text("widgetCapturePhoto")
        case .voice: L.text("widgetCaptureVoice")
        }
    }

    var link: URL {
        switch self {
        case .note: WidgetLink.newNote()
        case .checklist: WidgetLink.newNote(start: "checklist")
        case .photo: WidgetLink.newNote(start: "photo")
        case .voice: WidgetLink.newNote(start: "voice")
        }
    }
}

struct CaptureWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var scheme
    @Environment(\.widgetRenderingMode) private var mode

    var body: some View {
        let style = WidgetStyle(scheme: scheme, mode: mode)
        Group {
            switch family {
            case .accessoryCircular:
                ZStack {
                    AccessoryWidgetBackground()
                    IconView(icon: .squarePen, size: 26)
                }
                .widgetURL(WidgetLink.newNote())
                .accessibilityLabel(L.text("noteNew"))
            case .systemMedium:
                medium(style)
            default:
                small(style)
            }
        }
        .widgetTextSize()
        .containerBackground(for: .widget) { family == .accessoryCircular ? Color.clear : style.page }
    }

    /// Small widgets take taps through intents, not links.
    private func small(_ style: WidgetStyle) -> some View {
        Grid(horizontalSpacing: 7, verticalSpacing: 7) {
            GridRow {
                tile(.note, style)
                tile(.checklist, style)
            }
            GridRow {
                tile(.photo, style)
                tile(.voice, style)
            }
        }
        .padding(11)
    }

    private func medium(_ style: WidgetStyle) -> some View {
        VStack(spacing: 7) {
            Link(destination: CaptureStart.note.link) {
                HStack(spacing: 10) {
                    IconView(icon: .squarePen, size: 20)
                    Text(L.text("noteNew"))
                        .font(.anchor(15.5, weight: 620))
                        .tracking(-0.15)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 16)
                .frame(maxWidth: .infinity)
                .frame(height: 54)
                .onSolid(RoundedRectangle(cornerRadius: 13, style: .continuous), fill: style.inverse, ink: style.onInverse, style: style)
            }
            HStack(spacing: 7) {
                ForEach([CaptureStart.checklist, .photo, .voice], id: \.self) { start in
                    Link(destination: start.link) { tileFace(start, style, isMain: false) }
                }
            }
        }
        .padding(11)
    }

    private func tile(_ start: CaptureStart, _ style: WidgetStyle) -> some View {
        Button(intent: OpenLinkIntent(start.link)) {
            tileFace(start, style, isMain: start == .note)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func tileFace(_ start: CaptureStart, _ style: WidgetStyle, isMain: Bool) -> some View {
        let shape = RoundedRectangle(cornerRadius: 13, style: .continuous)
        let face = VStack(spacing: 6) {
            IconView(icon: start.icon, size: 21, lineWidth: 1.9)
            Text(start.label)
                .font(.anchor(12, weight: 620))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        if isMain {
            face.onSolid(shape, fill: style.inverse, ink: style.onInverse, style: style)
        } else {
            face
                .foregroundStyle(style.text)
                .background(shape.fill(style.tile))
                .overlay(shape.strokeBorder(style.tileEdge, lineWidth: 1))
        }
    }
}
