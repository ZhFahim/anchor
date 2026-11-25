import AppIntents
import SwiftUI
import WidgetKit

// Buttons for Control Center, the Lock Screen and the Action button.

struct NewNoteControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "com.zhfahim.anchor.control.newNote") {
            ControlWidgetButton(action: OpenLinkIntent(WidgetLink.newNote())) {
                Label("noteNew", systemImage: "square.and.pencil")
            }
        }
        .displayName("noteNew")
    }
}

struct NewChecklistControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "com.zhfahim.anchor.control.newChecklist") {
            ControlWidgetButton(action: OpenLinkIntent(WidgetLink.newNote(start: "checklist"))) {
                Label("widgetNewChecklist", systemImage: "checklist")
            }
        }
        .displayName("widgetNewChecklist")
    }
}

struct VoiceNoteControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "com.zhfahim.anchor.control.voiceNote") {
            ControlWidgetButton(action: OpenLinkIntent(WidgetLink.newNote(start: "voice"))) {
                Label("widgetRecordVoiceNote", systemImage: "mic")
            }
        }
        .displayName("widgetRecordVoiceNote")
    }
}
