import SwiftUI
import WidgetKit

@main
struct AnchorWidgetsBundle: WidgetBundle {
    var body: some Widget {
        NotesWidget()
        NoteWidget()
        CaptureWidget()
        RemindersWidget()
        NewNoteControl()
        NewChecklistControl()
        VoiceNoteControl()
    }
}

extension WidgetSnapshot {
    /// The app's snapshot; the widget gallery shows sample notes when there
    /// are none to show yet.
    static func current(isPreview: Bool = false) -> WidgetSnapshot? {
        let snapshot = WidgetFolder.read()
        if isPreview, snapshot?.notes.isEmpty ?? true { return .sample }
        return snapshot
    }

    static var sample: WidgetSnapshot {
        func check(_ text: String, _ index: Int, done: Bool = false) -> WidgetLine {
            WidgetLine(kind: .check, text: text, isDone: done, index: index)
        }
        func note(_ id: String, _ title: String, _ palette: String, pinned: Bool = false, reminder: Bool = false, open: Int = 0, _ lines: [WidgetLine]) -> WidgetNote {
            WidgetNote(id: id, title: title, palette: palette, pinned: pinned, canEdit: true, reminder: reminder, tagIds: [], open: open, checked: 0, more: false, lines: lines)
        }
        let notes = [
            note("groceries", "Groceries", "yellow", pinned: true, open: 6, [
                check("Oat milk", 0), check("Sourdough loaf", 1), check("Coffee beans", 2),
                check("Lemons", 3), check("Greek yogurt", 4), check("Spinach", 5),
            ]),
            note("goals", "Week goals", "green", pinned: true, [WidgetLine(kind: .text, text: "Ship the sync fix and tidy up the editor toolbar.")]),
            note("dentist", "Call the dentist", "red", reminder: true, [WidgetLine(kind: .text, text: "About moving Thursday’s appointment")]),
            note("lisbon", "Lisbon trip", "teal", [WidgetLine(kind: .text, text: "Five days in Lisbon, with a day trip to Sintra.")]),
            note("soup", "Lentil soup", "orange", [WidgetLine(kind: .text, text: "Red lentils, cumin, lemon and a little chili.")]),
            note("books", "Books to read", "purple", open: 3, [check("The Overstory", 0), check("Piranesi", 1), check("Project Hail Mary", 2)]),
        ]
        let soon = Date().addingTimeInterval(2 * 3600).timeIntervalSince1970 * 1000
        return WidgetSnapshot(
            version: 1,
            signedIn: true,
            notes: notes,
            tags: [],
            reminders: [WidgetReminder(noteId: "dentist", at: soon, repeats: false)]
        )
    }
}
