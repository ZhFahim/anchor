package com.zhfahim.anchor.widget

import org.json.JSONArray
import org.json.JSONObject

/** What the app writes for the widgets, as lib/features/home_widget/domain/widget_snapshot.dart builds it. */
data class WidgetSnapshot(
    val signedIn: Boolean,
    val notes: List<WidgetNote>,
    val tags: List<WidgetTag>,
    val reminders: List<WidgetReminder>,
) {
    fun note(id: String?): WidgetNote? = notes.firstOrNull { it.id == id }

    fun tag(id: String?): WidgetTag? = tags.firstOrNull { it.id == id }

    companion object {
        val SIGNED_OUT = WidgetSnapshot(false, emptyList(), emptyList(), emptyList())

        fun parse(json: String): WidgetSnapshot {
            val root = JSONObject(json)
            return WidgetSnapshot(
                signedIn = root.optBoolean("signedIn"),
                notes = root.optJSONArray("notes").objects().map(::note),
                tags = root.optJSONArray("tags").objects().map { WidgetTag(it.optString("id"), it.optString("name")) },
                reminders = root.optJSONArray("reminders").objects().map {
                    WidgetReminder(it.optString("noteId"), it.optLong("at"), it.optBoolean("repeats"))
                },
            )
        }

        private fun note(json: JSONObject) = WidgetNote(
            id = json.optString("id"),
            title = json.optString("title"),
            palette = json.optString("palette"),
            pinned = json.optBoolean("pinned"),
            canEdit = json.optBoolean("canEdit", true),
            hasReminder = json.optBoolean("reminder"),
            tagIds = json.optJSONArray("tagIds")?.let { tags -> (0 until tags.length()).map(tags::optString) } ?: emptyList(),
            open = json.optInt("open"),
            checked = json.optInt("checked"),
            lines = json.optJSONArray("lines").objects().map {
                WidgetLine(
                    kind = it.optString("k", "text"),
                    text = it.optString("t"),
                    isDone = it.optBoolean("d"),
                    index = if (it.has("i")) it.optInt("i") else null,
                    level = it.optInt("l"),
                    count = it.optInt("n"),
                    marker = if (it.has("m")) it.optString("m") else null,
                )
            },
        )

        private fun JSONArray?.objects(): List<JSONObject> =
            if (this == null) emptyList() else (0 until length()).mapNotNull(::optJSONObject)
    }
}

data class WidgetNote(
    val id: String,
    val title: String,
    val palette: String,
    val pinned: Boolean,
    val canEdit: Boolean,
    val hasReminder: Boolean,
    val tagIds: List<String>,
    val open: Int,
    val checked: Int,
    val lines: List<WidgetLine>,
) {
    val hasChecklist: Boolean get() = lines.any { it.isCheck || it.isFolded }

    /** The title, or the first line of a note without one when that line is words, not a checklist item; else null. */
    val name: String?
        get() = title.ifEmpty { lines.getOrNull(nameLine)?.text }

    /** Lines under the name: a note without a title already shows its first. */
    val bodyLines: List<WidgetLine>
        get() = if (nameLine < 0) lines else lines.drop(nameLine + 1)

    private val nameLine: Int
        get() {
            if (title.isNotEmpty()) return -1
            val first = lines.indexOfFirst { !it.isFolded && it.text.isNotEmpty() }
            return if (first < 0 || lines[first].isCheck) -1 else first
        }

    /** Folded checked items at the end of the note's checklists. */
    val foldedCount: Int get() = lines.filter { it.isFolded }.sumOf { it.count }
}

data class WidgetLine(
    /** text, heading, quote, code, bullet, number, check or folded. */
    val kind: String,
    val text: String,
    val isDone: Boolean,
    /** The item's line in the note, for ticks. */
    val index: Int?,
    val level: Int,
    /** How many checked items a folded line stands for. */
    val count: Int,
    val marker: String?,
) {
    val isCheck: Boolean get() = kind == "check"
    val isFolded: Boolean get() = kind == "folded"
}

data class WidgetTag(val id: String, val name: String)

data class WidgetReminder(val noteId: String, val at: Long, val repeats: Boolean)
