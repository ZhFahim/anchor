package com.zhfahim.anchor.widget

import android.content.Context
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.Image
import androidx.glance.ImageProvider
import androidx.glance.LocalContext
import androidx.glance.LocalGlanceId
import androidx.glance.LocalSize
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.GlanceAppWidgetManager
import androidx.glance.appwidget.GlanceAppWidgetReceiver
import androidx.glance.appwidget.SizeMode
import androidx.glance.appwidget.lazy.GridCells
import androidx.glance.appwidget.lazy.LazyColumn
import androidx.glance.appwidget.lazy.LazyVerticalGrid
import androidx.glance.appwidget.lazy.items
import androidx.glance.appwidget.provideContent
import androidx.glance.currentState
import androidx.glance.layout.Alignment
import androidx.glance.layout.Box
import androidx.glance.layout.Column
import androidx.glance.layout.Row
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.fillMaxWidth
import androidx.glance.layout.height
import androidx.glance.layout.padding
import androidx.glance.layout.size
import androidx.glance.layout.width
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import com.zhfahim.anchor.R

/** The keys a placed widget keeps what it shows under. */
object WidgetSettings {
    val show = stringPreferencesKey("show")
    val tagId = stringPreferencesKey("tagId")
    val noteId = stringPreferencesKey("noteId")
}

/** Kept under its first name so widgets placed before Glance stay. */
class NotesWidgetProvider : GlanceAppWidgetReceiver() {
    override val glanceAppWidget = NotesWidget()
}

/** Your notes as cards: all of them, the pinned ones, or one tag. */
class NotesWidget : GlanceAppWidget() {
    override val sizeMode = SizeMode.Exact

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        if (WidgetStore.snapshot.value == null) WidgetStore.load(context)
        provideContent {
            val snapshot by WidgetStore.snapshot.collectAsState()
            NotesContent(snapshot, currentState())
        }
    }
}

@Composable
private fun NotesContent(snapshot: WidgetSnapshot?, settings: Preferences) {
    val context = LocalContext.current
    val size = LocalSize.current
    Box(modifier = GlanceModifier.fillMaxSize().tinted(R.drawable.widget_background, WidgetColors.page)) {
        if (snapshot?.signedIn != true) {
            SignedOutMessage(isLoaded = snapshot != null)
            return@Box
        }
        val show = settings[WidgetSettings.show] ?: "all"
        val tag = snapshot.tag(settings[WidgetSettings.tagId])
        // The launcher gets every card at once, so a widget holds the first ones.
        val notes = when {
            show == "pinned" -> snapshot.notes.filter { it.pinned }
            show == "tag" && tag != null -> snapshot.notes.filter { tag.id in it.tagIds }
            else -> snapshot.notes
        }.take(MAX_CARDS)
        val label = when {
            show == "pinned" -> context.getString(R.string.widget_pinned)
            show == "tag" && tag != null -> tag.name
            else -> context.getString(R.string.widget_notes)
        }
        val (emptyTitle, emptyHint) = when {
            show == "pinned" -> R.string.widget_no_pinned to R.string.widget_no_pinned_hint
            show == "tag" && tag != null -> R.string.widget_no_tagged to R.string.widget_tag_hint
            else -> R.string.widget_empty to R.string.widget_empty_hint
        }
        Column(modifier = GlanceModifier.fillMaxSize()) {
            Header(label, tagId = tag?.id?.takeIf { show == "tag" }, isWide = size.width > 200.dp)
            val rest = GlanceModifier.defaultWeight().fillMaxWidth()
            when {
                notes.isEmpty() -> Message(
                    icon = R.drawable.widget_icon_notebook_pen,
                    title = context.getString(emptyTitle),
                    text = context.getString(emptyHint),
                    modifier = rest,
                    showsIcon = size.height > 200.dp,
                )
                size.width >= 300.dp -> CardGrid(notes, rest)
                else -> CardList(notes, rest, showsLine = size.height > 140.dp || size.width > 200.dp)
            }
        }
    }
}

private const val MAX_CARDS = 50

@Composable
private fun Header(label: String, tagId: String?, isWide: Boolean) {
    val context = LocalContext.current
    val appWidgetId = GlanceAppWidgetManager(context).getAppWidgetId(LocalGlanceId.current)
    Row(
        modifier = GlanceModifier.fillMaxWidth().height(56.dp).padding(start = 15.dp, end = 9.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        if (isWide) {
            Image(
                provider = ImageProvider(R.mipmap.launcher_icon),
                contentDescription = context.getString(R.string.widget_open_app),
                modifier = GlanceModifier.size(28.dp).clickable(WidgetLinks.open(context)),
            )
            Spacer(GlanceModifier.width(10.dp))
        }
        Row(
            modifier = GlanceModifier.defaultWeight().clickable(WidgetLinks.setup(context, appWidgetId)),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            // A long name takes the row, so the chevron keeps its place at the end.
            Text(
                label,
                style = textStyle(WidgetColors.text, 16.sp, FontWeight.Medium),
                maxLines = 1,
                modifier = if (label.length > 14) GlanceModifier.defaultWeight() else GlanceModifier,
            )
            Spacer(GlanceModifier.width(4.dp))
            Icon(R.drawable.widget_icon_chevron_down, 18.dp, WidgetColors.muted)
        }
        PlusButton(38.dp, WidgetLinks.newNote(context, tag = tagId), context.getString(R.string.widget_new_note))
    }
}

@Composable
private fun CardList(notes: List<WidgetNote>, modifier: GlanceModifier, showsLine: Boolean) {
    LazyColumn(modifier = modifier.padding(horizontal = 10.dp)) {
        items(notes, itemId = { it.id.hashCode().toLong() }) { note ->
            Box(modifier = GlanceModifier.fillMaxWidth().padding(bottom = 6.dp)) {
                Card(note, lines = if (showsLine) 1 else 0)
            }
        }
    }
}

@Composable
private fun CardGrid(notes: List<WidgetNote>, modifier: GlanceModifier) {
    LazyVerticalGrid(
        gridCells = GridCells.Fixed(2),
        modifier = modifier.padding(horizontal = 7.dp),
    ) {
        items(notes, itemId = { it.id.hashCode().toLong() }) { note ->
            // A grid row is as tall as its first card, so every card is one height.
            Box(modifier = GlanceModifier.fillMaxWidth().padding(start = 3.dp, end = 3.dp, bottom = 6.dp)) {
                Card(note, lines = 2, height = 84.dp * maxOf(1f, LocalContext.current.resources.configuration.fontScale))
            }
        }
    }
}

/** A note's card: its title, then a few lines or open items. */
@Composable
private fun Card(note: WidgetNote, lines: Int, height: Dp? = null) {
    val context = LocalContext.current
    val palette = NotePalettes.of(note.palette)
    val preview = note.bodyLines.filter { !it.isFolded && !(it.isCheck && it.isDone) && it.text.isNotEmpty() }
    val shown = preview.take(lines)
    NoteCard(
        palette,
        WidgetLinks.note(context, note.id),
        if (height == null) GlanceModifier.fillMaxWidth() else GlanceModifier.fillMaxWidth().height(height),
        isFixedHeight = height != null,
    ) {
        Column(modifier = GlanceModifier.fillMaxWidth().padding(start = 14.dp, top = 11.dp, end = 14.dp, bottom = 12.dp)) {
            Row(modifier = GlanceModifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                Text(
                    note.name ?: context.getString(R.string.widget_untitled),
                    style = textStyle(WidgetColors.text, 14.sp, FontWeight.Medium),
                    maxLines = 1,
                    modifier = GlanceModifier.defaultWeight(),
                )
                if (note.pinned) {
                    Spacer(GlanceModifier.width(8.dp))
                    Icon(R.drawable.widget_icon_pin, 14.dp, palette.mutedColor())
                }
                if (note.hasReminder) {
                    Spacer(GlanceModifier.width(8.dp))
                    Icon(R.drawable.widget_icon_bell, 14.dp, palette.mutedColor())
                }
            }
            if (lines == 1 && shown.isNotEmpty()) {
                val text = if (note.hasChecklist && shown.all { it.isCheck }) {
                    preview.filter { it.isCheck }.joinToString(", ") { it.text }
                } else {
                    shown.first().text
                }
                Text(text, style = textStyle(palette.mutedColor(), 12.5.sp), maxLines = 1)
            } else if (shown.none { it.isCheck }) {
                Text(
                    shown.joinToString("\n") { it.prefixed() },
                    style = textStyle(palette.mutedColor(), 12.5.sp),
                    maxLines = lines,
                )
            } else {
                shown.forEach { line ->
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        if (line.isCheck) {
                            CheckBox(isDone = false, size = 11.dp, edge = palette.mutedColor(), inside = palette.bgColor())
                            Spacer(GlanceModifier.width(6.dp))
                        }
                        Text(
                            line.prefixed(),
                            style = textStyle(palette.mutedColor(), 12.5.sp),
                            maxLines = 1,
                        )
                    }
                }
            }
        }
    }
}

/** A line's text with its bullet or number. */
fun WidgetLine.prefixed(): String = when (kind) {
    "bullet" -> "• $text"
    "number" -> "${marker ?: ""} $text"
    else -> text
}
