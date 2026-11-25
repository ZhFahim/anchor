package com.zhfahim.anchor.widget

import android.content.Context
import android.content.Intent
import android.text.format.DateFormat
import android.text.format.DateUtils
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.LocalContext
import androidx.glance.LocalSize
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.GlanceAppWidgetReceiver
import androidx.glance.appwidget.SizeMode
import androidx.glance.appwidget.lazy.LazyColumn
import androidx.glance.appwidget.lazy.items
import androidx.glance.appwidget.provideContent
import androidx.glance.appwidget.updateAll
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
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextAlign
import com.zhfahim.anchor.R
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import java.util.Calendar
import java.util.Date

class RemindersWidgetReceiver : GlanceAppWidgetReceiver() {
    override val glanceAppWidget = RemindersWidget()

    /** The alarm ReminderWake sets as each reminder rings, and a new clock time or time zone. */
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action !in WAKES) return super.onReceive(context, intent)
        val pending = goAsync()
        CoroutineScope(Dispatchers.Default).launch {
            try {
                // A wake can start a fresh process, with no snapshot read yet.
                WidgetStore.load(context)
                RemindersWidget().updateAll(context)
                ReminderWake.update(context, WidgetStore.snapshot.value)
            } finally {
                pending.finish()
            }
        }
    }

    companion object {
        const val ACTION_WAKE = "com.zhfahim.anchor.widget.REMINDERS_WAKE"
        private val WAKES = setOf(ACTION_WAKE, Intent.ACTION_TIME_CHANGED, Intent.ACTION_TIMEZONE_CHANGED)
    }
}

/** The next reminder in its note's color, or a list of what is coming. */
class RemindersWidget : GlanceAppWidget() {
    override val sizeMode = SizeMode.Exact

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        if (WidgetStore.snapshot.value == null) WidgetStore.load(context)
        // A reboot clears the wake alarm, and a new widget needs one.
        ReminderWake.schedule(context, WidgetStore.snapshot.value)
        provideContent {
            val snapshot by WidgetStore.snapshot.collectAsState()
            RemindersContent(snapshot)
        }
    }
}

private data class Ring(val reminder: WidgetReminder, val note: WidgetNote)

@Composable
private fun RemindersContent(snapshot: WidgetSnapshot?) {
    val context = LocalContext.current
    val size = LocalSize.current
    val now = System.currentTimeMillis()
    // Each note's next ring, soonest first.
    val rings = snapshot?.reminders.orEmpty()
        .filter { it.at > now }
        .distinctBy { it.noteId }
        .mapNotNull { reminder -> snapshot?.note(reminder.noteId)?.let { Ring(reminder, it) } }
    val next = rings.firstOrNull()
    val isList = size.width >= 250.dp && size.height >= 160.dp
    val background = if (!isList && next != null) NotePalettes.of(next.note.palette).bgColor() else WidgetColors.page
    Box(modifier = GlanceModifier.fillMaxSize().tinted(R.drawable.widget_background, background)) {
        when {
            snapshot?.signedIn != true -> SignedOutMessage(isLoaded = snapshot != null)
            next == null -> Message(
                icon = R.drawable.widget_icon_bell,
                title = context.getString(R.string.widget_no_reminders),
                text = null,
            )
            isList -> RingList(rings)
            else -> NextRing(next, more = rings.size - 1)
        }
    }
}

@Composable
private fun NextRing(ring: Ring, more: Int) {
    val context = LocalContext.current
    val palette = NotePalettes.of(ring.note.palette)
    val size = LocalSize.current
    val isCompact = size.height < 160.dp
    // A bold "12:45 PM" is about 4.4 times its size wide, and larger system text scales it.
    val padding = if (isCompact) 14.dp else 18.dp
    val fontScale = context.resources.configuration.fontScale
    val timeSize = minOf(
        if (isCompact) 26f else 32f,
        (size.width - padding * 2).value / 4.4f / fontScale,
    ).sp
    Column(
        modifier = GlanceModifier.fillMaxSize()
            .padding(horizontal = padding, vertical = if (isCompact) 12.dp else 16.dp)
            .clickable(WidgetLinks.note(context, ring.note.id)),
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            if (size.width >= 130.dp) {
                Icon(R.drawable.widget_icon_bell_ring, 15.dp, palette.mutedColor())
                Spacer(GlanceModifier.width(5.dp))
            }
            Text(dayOf(context, ring.reminder.at), style = textStyle(palette.mutedColor(), 13.sp, FontWeight.Medium), maxLines = 1)
        }
        Spacer(GlanceModifier.height(if (isCompact) 6.dp else 8.dp))
        Text(timeOf(context, ring.reminder.at), style = textStyle(WidgetColors.text, timeSize, FontWeight.Bold), maxLines = 1)
        Spacer(GlanceModifier.height(if (isCompact) 2.dp else 4.dp))
        Text(
            ring.note.name ?: context.getString(R.string.widget_untitled),
            style = textStyle(WidgetColors.text, 15.sp, FontWeight.Medium),
            maxLines = if (isCompact) 1 else 2,
        )
        Spacer(GlanceModifier.defaultWeight())
        if (more > 0 && size.height >= 130.dp * fontScale) {
            Text(context.getString(R.string.widget_more, more), style = textStyle(palette.mutedColor(), 12.5.sp, FontWeight.Medium))
        }
    }
}

@Composable
private fun RingList(rings: List<Ring>) {
    val context = LocalContext.current
    Column(modifier = GlanceModifier.fillMaxSize()) {
        Row(
            modifier = GlanceModifier.fillMaxWidth().height(56.dp).padding(start = 18.dp, end = 12.dp)
                .clickable(WidgetLinks.open(context)),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Icon(R.drawable.widget_icon_bell, 18.dp, WidgetColors.muted)
            Spacer(GlanceModifier.width(10.dp))
            Text(context.getString(R.string.widget_reminders_name), style = textStyle(WidgetColors.text, 16.sp, FontWeight.Medium))
        }
        LazyColumn(modifier = GlanceModifier.defaultWeight().fillMaxWidth().padding(horizontal = 10.dp)) {
            items(rings, itemId = { "${it.note.id}-${it.reminder.at}".hashCode().toLong() }) { ring ->
                Box(modifier = GlanceModifier.fillMaxWidth().padding(bottom = 6.dp)) {
                    RingCard(ring)
                }
            }
        }
    }
}

@Composable
private fun RingCard(ring: Ring) {
    val context = LocalContext.current
    val palette = NotePalettes.of(ring.note.palette)
    val firstLine = ring.note.bodyLines.firstOrNull { it.text.isNotEmpty() && !it.isFolded }?.text
    NoteCard(palette, WidgetLinks.note(context, ring.note.id), GlanceModifier.fillMaxWidth()) {
        Row(
            modifier = GlanceModifier.fillMaxWidth().padding(horizontal = 14.dp, vertical = 10.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Column(modifier = GlanceModifier.defaultWeight()) {
                Text(
                    ring.note.name ?: context.getString(R.string.widget_untitled),
                    style = textStyle(WidgetColors.text, 14.sp, FontWeight.Medium),
                    maxLines = 1,
                )
                if (firstLine != null) {
                    Text(firstLine, style = textStyle(palette.mutedColor(), 12.sp), maxLines = 1)
                }
            }
            Spacer(GlanceModifier.width(10.dp))
            Column(horizontalAlignment = Alignment.End) {
                Text(timeOf(context, ring.reminder.at), style = textStyle(WidgetColors.text, 14.sp, FontWeight.Medium, align = TextAlign.End))
                Row(verticalAlignment = Alignment.CenterVertically) {
                    if (ring.reminder.repeats) {
                        Icon(R.drawable.widget_icon_repeat, 11.dp, palette.mutedColor())
                        Spacer(GlanceModifier.width(4.dp))
                    }
                    Text(dayOf(context, ring.reminder.at), style = textStyle(palette.mutedColor(), 12.sp, align = TextAlign.End))
                }
            }
        }
    }
}

/** Today, Tomorrow, a weekday within a week, or a short date. */
private fun dayOf(context: Context, at: Long): String {
    val day = Calendar.getInstance().apply { timeInMillis = at }
    val today = Calendar.getInstance()
    // Rounded: a day the clocks change on is 23 or 25 hours long.
    val days = Math.round((startOfDay(day) - startOfDay(today)).toDouble() / DateUtils.DAY_IN_MILLIS).toInt()
    return when {
        days <= 0 -> context.getString(R.string.widget_today)
        days == 1 -> context.getString(R.string.widget_tomorrow)
        days < 7 -> DateUtils.formatDateTime(context, at, DateUtils.FORMAT_SHOW_WEEKDAY)
        else -> DateUtils.formatDateTime(context, at, DateUtils.FORMAT_SHOW_DATE or DateUtils.FORMAT_ABBREV_MONTH or DateUtils.FORMAT_NO_YEAR)
    }
}

private fun startOfDay(day: Calendar): Long = (day.clone() as Calendar).apply {
    set(Calendar.HOUR_OF_DAY, 0)
    set(Calendar.MINUTE, 0)
    set(Calendar.SECOND, 0)
    set(Calendar.MILLISECOND, 0)
}.timeInMillis

/** In the phone's 12 or 24 hour clock. */
private fun timeOf(context: Context, at: Long): String = DateFormat.getTimeFormat(context).format(Date(at))
