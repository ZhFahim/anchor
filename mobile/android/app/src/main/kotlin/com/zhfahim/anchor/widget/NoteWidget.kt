package com.zhfahim.anchor.widget

import android.content.Context
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.datastore.preferences.core.Preferences
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.LocalContext
import androidx.glance.LocalGlanceId
import androidx.glance.LocalSize
import androidx.glance.action.ActionParameters
import androidx.glance.action.actionParametersOf
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.GlanceAppWidgetManager
import androidx.glance.appwidget.GlanceAppWidgetReceiver
import androidx.glance.appwidget.SizeMode
import androidx.glance.appwidget.action.ActionCallback
import androidx.glance.appwidget.action.actionRunCallback
import androidx.glance.appwidget.lazy.LazyColumn
import androidx.glance.appwidget.lazy.itemsIndexed
import androidx.glance.appwidget.provideContent
import androidx.glance.appwidget.updateAll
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
import androidx.glance.layout.width
import androidx.glance.semantics.contentDescription
import androidx.glance.semantics.semantics
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import com.zhfahim.anchor.R

class NoteWidgetReceiver : GlanceAppWidgetReceiver() {
    override val glanceAppWidget = NoteWidget()
}

/** One note, with a checklist that ticks right on the home screen. */
class NoteWidget : GlanceAppWidget() {
    override val sizeMode = SizeMode.Exact

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        if (WidgetStore.snapshot.value == null) WidgetStore.load(context)
        provideContent {
            val snapshot by WidgetStore.snapshot.collectAsState()
            NoteContent(snapshot, currentState())
        }
    }
}

@Composable
private fun NoteContent(snapshot: WidgetSnapshot?, settings: Preferences) {
    val context = LocalContext.current
    val appWidgetId = GlanceAppWidgetManager(context).getAppWidgetId(LocalGlanceId.current)
    val noteId = settings[WidgetSettings.noteId]
    // Until a note is picked it shows the first, pinned ones first.
    val note = if (noteId == null) snapshot?.notes?.firstOrNull() else snapshot?.note(noteId)
    val background = note?.let { NotePalettes.of(it.palette).bgColor() } ?: WidgetColors.page
    Box(modifier = GlanceModifier.fillMaxSize().tinted(R.drawable.widget_background, background)) {
        when {
            snapshot?.signedIn != true -> SignedOutMessage(isLoaded = snapshot != null)
            note != null -> NoteBody(note)
            noteId != null -> Message(
                icon = R.drawable.widget_icon_trash,
                title = context.getString(R.string.widget_note_gone),
                text = context.getString(R.string.widget_pick_another),
                modifier = GlanceModifier.fillMaxSize().clickable(WidgetLinks.setup(context, appWidgetId)),
            )
            else -> Message(
                icon = R.drawable.widget_icon_notebook_pen,
                title = context.getString(R.string.widget_empty),
                text = null,
                action = context.getString(R.string.widget_new_note) to WidgetLinks.newNote(context),
            )
        }
    }
}

@Composable
private fun NoteBody(note: WidgetNote) {
    val context = LocalContext.current
    val size = LocalSize.current
    val palette = NotePalettes.of(note.palette)
    val isSmall = size.width < 250.dp
    val lines = note.bodyLines.filter { it.text.isNotEmpty() || it.isFolded }
    Column(modifier = GlanceModifier.fillMaxSize()) {
        Row(
            modifier = GlanceModifier.fillMaxWidth()
                .padding(start = 18.dp, top = if (isSmall) 14.dp else 10.dp, end = 10.dp, bottom = 6.dp)
                .clickable(WidgetLinks.note(context, note.id)),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(
                note.name ?: context.getString(R.string.widget_untitled),
                style = textStyle(WidgetColors.text, 17.sp, FontWeight.Medium),
                maxLines = 1,
                modifier = GlanceModifier.defaultWeight(),
            )
            when {
                !note.canEdit -> ViewOnly(palette, showsWords = !isSmall)
                note.hasChecklist -> {
                    val left = context.getString(R.string.widget_items_left, note.open)
                    Text(
                        if (isSmall) "${note.open}" else left,
                        style = textStyle(palette.mutedColor(), 13.5.sp, FontWeight.Medium),
                        modifier = GlanceModifier.padding(start = 8.dp, end = if (isSmall) 8.dp else 4.dp)
                            .semantics { contentDescription = left },
                    )
                    if (!isSmall) {
                        PlusButton(38.dp, WidgetLinks.addItem(context, note.id), context.getString(R.string.widget_add_item))
                    }
                }
                note.pinned -> {
                    Icon(R.drawable.widget_icon_pin, 14.dp, palette.mutedColor())
                    Spacer(GlanceModifier.width(8.dp))
                }
            }
        }
        LazyColumn(modifier = GlanceModifier.defaultWeight().fillMaxWidth().padding(start = 18.dp, end = 12.dp)) {
            itemsIndexed(lines, itemId = { at, _ -> at.toLong() }) { _, line ->
                when {
                    line.isCheck -> CheckRow(note, line, palette, rowHeight = if (isSmall) 34 else 40)
                    line.isFolded -> FoldedRow(line.count, palette)
                    else -> TextRow(note, line, palette)
                }
            }
        }
    }
}

@Composable
private fun ViewOnly(palette: NotePalette, showsWords: Boolean) {
    val context = LocalContext.current
    Row(
        modifier = GlanceModifier.height(24.dp).tinted(R.drawable.widget_pill, palette.surfaceColor()).padding(horizontal = 9.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Icon(R.drawable.widget_icon_eye, 13.dp, palette.mutedColor())
        if (showsWords) {
            Spacer(GlanceModifier.width(4.dp))
            Text(context.getString(R.string.widget_view_only), style = textStyle(palette.mutedColor(), 12.sp, FontWeight.Medium))
        }
    }
}

@Composable
private fun CheckRow(note: WidgetNote, line: WidgetLine, palette: NotePalette, rowHeight: Int) {
    val index = line.index
    val tick = if (note.canEdit && index != null) {
        actionRunCallback<TickItemAction>(
            actionParametersOf(
                TickItemAction.noteId to note.id,
                TickItemAction.index to index,
                TickItemAction.text to line.text,
                TickItemAction.isDone to !line.isDone,
            ),
        )
    } else {
        null
    }
    val state = LocalContext.current.getString(if (line.isDone) R.string.widget_checked else R.string.widget_not_checked)
    Row(
        modifier = GlanceModifier.fillMaxWidth().height(rowHeight.dp)
            .padding(start = (minOf(line.level, 3) * 16).dp)
            .semantics { contentDescription = "${line.text}, $state" }
            .let { if (tick != null) it.clickable(tick) else it },
        verticalAlignment = Alignment.CenterVertically,
    ) {
        CheckBox(
            isDone = line.isDone,
            size = 20.dp,
            edge = if (note.canEdit) palette.mutedColor() else palette.borderColor(),
            inside = palette.bgColor(),
        )
        Spacer(GlanceModifier.width(12.dp))
        Text(
            line.text,
            style = textStyle(
                if (line.isDone) palette.mutedColor() else WidgetColors.text,
                15.sp,
                isStruck = line.isDone,
            ),
            maxLines = 1,
        )
    }
}

@Composable
private fun FoldedRow(count: Int, palette: NotePalette) {
    val context = LocalContext.current
    Row(modifier = GlanceModifier.fillMaxWidth().height(40.dp), verticalAlignment = Alignment.CenterVertically) {
        Spacer(GlanceModifier.width(1.dp))
        Icon(R.drawable.widget_icon_check_check, 18.dp, palette.mutedColor())
        Spacer(GlanceModifier.width(13.dp))
        Text(context.getString(R.string.widget_items_checked, count), style = textStyle(palette.mutedColor(), 14.sp))
    }
}

@Composable
private fun TextRow(note: WidgetNote, line: WidgetLine, palette: NotePalette) {
    val context = LocalContext.current
    val color = if (line.kind == "quote" || line.kind == "code") palette.mutedColor() else WidgetColors.text
    Text(
        line.prefixed(),
        style = textStyle(color, 14.5.sp, if (line.kind == "heading") FontWeight.Medium else FontWeight.Normal),
        modifier = GlanceModifier.fillMaxWidth()
            .padding(start = (minOf(line.level, 3) * 16).dp, top = 3.dp, bottom = 3.dp)
            .clickable(WidgetLinks.note(context, note.id)),
    )
}

/** Saves a tick for the app and redraws the widgets at once. */
class TickItemAction : ActionCallback {
    override suspend fun onAction(context: Context, glanceId: GlanceId, parameters: ActionParameters) {
        WidgetStore.saveTick(
            context,
            noteId = parameters[noteId] ?: return,
            index = parameters[index] ?: return,
            text = parameters[text] ?: return,
            isDone = parameters[isDone] ?: return,
        )
        NoteWidget().updateAll(context)
        NotesWidget().updateAll(context)
    }

    companion object {
        val noteId = ActionParameters.Key<String>("noteId")
        val index = ActionParameters.Key<Int>("index")
        val text = ActionParameters.Key<String>("text")
        val isDone = ActionParameters.Key<Boolean>("isDone")
    }
}
