import SwiftUI
import UIKit
import WidgetKit

struct WidgetStyle {
    let colors: AnchorColors
    /// Tinted, clear and Lock Screen widgets drop colors for the system's.
    let isMonochrome: Bool

    init(scheme: ColorScheme, mode: WidgetRenderingMode) {
        colors = scheme == .dark ? .dark : .light
        isMonochrome = mode != .fullColor
    }

    func note(_ palette: String) -> AnchorNoteColors {
        colors.notes[palette] ?? colors.notes[AnchorTokens.defaultNotePalette]!
    }

    var page: Color { colors.appPage }
    private static let monochromeMuted = Color.primary.opacity(0.8)

    var text: Color { isMonochrome ? .primary : colors.appText }
    var muted: Color { isMonochrome ? Self.monochromeMuted : colors.appMuted }
    var label: Color { isMonochrome ? .primary : colors.accentInk }
    var accent: Color { isMonochrome ? .primary : colors.accentStrong }
    var inverse: Color { isMonochrome ? .primary : colors.appInverse }
    var onInverse: Color { colors.appOnInverse }
    var tile: Color { isMonochrome ? Color.primary.opacity(0.1) : colors.appSurface }
    var tileEdge: Color { isMonochrome ? .clear : colors.appBorder.opacity(0.6) }

    func cardFill(_ palette: String) -> Color { isMonochrome ? Color.primary.opacity(0.09) : note(palette).bg }
    func cardEdge(_ palette: String) -> Color { isMonochrome ? .clear : note(palette).border }
    func noteMuted(_ palette: String) -> Color { isMonochrome ? Self.monochromeMuted : note(palette).muted }
    func noteSurface(_ palette: String) -> Color { isMonochrome ? Color.primary.opacity(0.12) : note(palette).surface }
}

extension Font {
    /// DM Sans, at a weight its variable file draws.
    static func anchor(_ size: CGFloat, weight: Int = 400) -> Font {
        let variations: [Int: CGFloat] = [
            0x7767_6874: CGFloat(weight), // wght
            0x6F70_737A: min(max(size, 9), 40), // opsz
        ]
        let descriptor = UIFontDescriptor(fontAttributes: [
            .family: "DM Sans",
            UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String): variations,
        ])
        // Grows with the phone's text size up to Extra Large.
        return Font(UIFontMetrics.default.scaledFont(for: UIFont(descriptor: descriptor, size: size), maximumPointSize: size * 19 / 17))
    }
}

struct IconView: View {
    let icon: AnchorIcon
    let size: CGFloat
    var lineWidth: CGFloat = 2

    var body: some View {
        icon.path
            .applying(CGAffineTransform(scaleX: size / 24, y: size / 24))
            .stroke(style: StrokeStyle(lineWidth: lineWidth * size / 24, lineCap: .round, lineJoin: .round))
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// A checklist box: an outline, or filled with a check once ticked.
struct CheckBox: View {
    let isDone: Bool
    let size: CGFloat
    let edge: Color
    let style: WidgetStyle

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                .strokeBorder(edge, lineWidth: max(1.3, size * 0.094))
                .opacity(isDone ? 0 : 1)
            if isDone {
                IconView(icon: .check, size: size * 0.7, lineWidth: 3.4)
                    .frame(width: size, height: size)
                    .onSolid(
                        RoundedRectangle(cornerRadius: size * 0.3, style: .continuous),
                        fill: style.accent,
                        ink: style.colors.checkMark,
                        style: style
                    )
            }
        }
        .frame(width: size, height: size)
    }
}

/// The round + that starts a note or adds an item.
struct PlusButton: View {
    let size: CGFloat
    let style: WidgetStyle

    var body: some View {
        IconView(icon: .plus, size: size * 0.57, lineWidth: 2.5)
            .frame(width: size, height: size)
            .onSolid(Circle(), fill: style.inverse, ink: style.onInverse, style: style)
    }
}

/// Signed out, nothing yet, or a note that is gone.
struct MessageView: View {
    let icon: AnchorIcon
    let title: String
    let text: String?
    var action: (label: String, url: URL)?
    let style: WidgetStyle
    var palette: String?
    @Environment(\.widgetFamily) private var family

    var body: some View {
        VStack(spacing: 6) {
            if family != .systemSmall || (text == nil && action == nil) {
                ZStack {
                    Circle().fill(palette.map(style.noteSurface) ?? style.tile)
                    IconView(icon: icon, size: 18)
                        .foregroundStyle(palette.map(style.noteMuted) ?? style.muted)
                }
                .frame(width: 36, height: 36)
                .padding(.bottom, 4)
            }
            Text(title)
                .font(.anchor(14.5, weight: 650))
                .foregroundStyle(style.text)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.85)
            if let text {
                Text(text)
                    .font(.anchor(12.5))
                    .foregroundStyle(palette.map(style.noteMuted) ?? style.muted)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.85)
            }
            if let action {
                Link(destination: action.url) {
                    Text(action.label)
                        .font(.anchor(13, weight: 620))
                        .padding(.horizontal, 14)
                        .frame(height: 30)
                        .onSolid(Capsule(), fill: style.inverse, ink: style.onInverse, style: style)
                }
                .padding(.top, 6)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// When a reminder rings, in words: Today, Tomorrow, a weekday, or a date.
enum ReminderWords {
    /// Counts from `now`, the entry's moment: WidgetKit draws entries ahead of time.
    static func day(_ date: Date, now: Date) -> String {
        switch days(to: date, from: now) {
        case 0: L.text("commonToday")
        case 1: L.text("commonTomorrow")
        case ..<7: date.formatted(.dateTime.weekday(.wide))
        default: date.formatted(.dateTime.month(.abbreviated).day())
        }
    }

    static func time(_ date: Date) -> String {
        date.formatted(date: .omitted, time: .shortened)
    }

    /// The time, after the day unless that is today: "Fri 3:00 PM".
    static func dayAndTime(_ date: Date, now: Date) -> String {
        let days = days(to: date, from: now)
        if days == 0 { return time(date) }
        let day = days == 1
            ? L.text("commonTomorrow")
            : days < 7 ? date.formatted(.dateTime.weekday(.abbreviated)) : date.formatted(.dateTime.month(.abbreviated).day())
        return "\(day) \(time(date))"
    }

    private static func days(to date: Date, from now: Date) -> Int {
        let calendar = Calendar.current
        return calendar.dateComponents([.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: date)).day ?? 0
    }

    /// The time with its AM or PM drawn smaller, where the language has one.
    static func bigTime(_ date: Date, size: CGFloat) -> AttributedString {
        var text = date.formatted(Date.FormatStyle(date: .omitted, time: .shortened).attributed)
        text.font = .anchor(size, weight: 700)
        let dayPeriods = text.runs.filter { $0.dateField == .amPM }.map(\.range)
        for range in dayPeriods {
            text[range].font = .anchor(size * 0.45, weight: 650)
        }
        return text
    }
}

extension View {
    func widgetTextSize() -> some View {
        dynamicTypeSize(...DynamicTypeSize.xLarge)
    }
}

extension View {
    /// Draws this glyph or label in `ink` on a solid `shape`. Tinted, clear and Lock Screen widgets paint a whole accent
    /// group in one color, so there the glyph is cut out of the shape instead.
    func onSolid(_ shape: some Shape, fill: Color, ink: Color, style: WidgetStyle) -> some View {
        modifier(OnSolid(shape: AnyShape(shape), fill: fill, ink: ink, isCutOut: style.isMonochrome))
    }
}

private struct OnSolid: ViewModifier {
    let shape: AnyShape
    let fill: Color
    let ink: Color
    let isCutOut: Bool

    func body(content: Content) -> some View {
        if isCutOut {
            content
                .foregroundStyle(Color.black)
                .blendMode(.destinationOut)
                .background(shape.fill(fill))
                .compositingGroup()
                .widgetAccentable()
        } else {
            content
                .foregroundStyle(ink)
                .background(shape.fill(fill))
                .widgetAccentable()
        }
    }
}
