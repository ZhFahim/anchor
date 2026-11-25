package com.zhfahim.anchor.widget

import android.content.Context
import androidx.annotation.DrawableRes
import androidx.annotation.StringRes
import androidx.compose.runtime.Composable
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.Image
import androidx.glance.ImageProvider
import androidx.glance.LocalContext
import androidx.glance.LocalSize
import androidx.glance.semantics.contentDescription
import androidx.glance.semantics.semantics
import androidx.glance.action.Action
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.GlanceAppWidgetReceiver
import androidx.glance.appwidget.SizeMode
import androidx.glance.appwidget.provideContent
import androidx.glance.ColorFilter
import androidx.glance.layout.Alignment
import androidx.glance.layout.Box
import androidx.glance.layout.Column
import androidx.glance.layout.Row
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxHeight
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.fillMaxWidth
import androidx.glance.layout.height
import androidx.glance.layout.padding
import androidx.glance.layout.size
import androidx.glance.layout.width
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.unit.ColorProvider
import com.zhfahim.anchor.R

class CaptureWidgetReceiver : GlanceAppWidgetReceiver() {
    override val glanceAppWidget = CaptureWidget()
}

/** Buttons that open the app on a new note, checklist, photo or recording. */
class CaptureWidget : GlanceAppWidget() {
    override val sizeMode = SizeMode.Exact

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        provideContent { CaptureContent() }
    }
}

private enum class Start(@DrawableRes val icon: Int, @StringRes val label: Int, val link: String?) {
    Note(R.drawable.widget_icon_square_pen, R.string.widget_capture_note, null),
    Checklist(R.drawable.widget_icon_list_checks, R.string.widget_checklist, "checklist"),
    Photo(R.drawable.widget_icon_camera, R.string.widget_capture_photo, "photo"),
    Voice(R.drawable.widget_icon_mic, R.string.widget_capture_voice, "voice"),
}

@Composable
private fun CaptureContent() {
    val size = LocalSize.current
    val isBar = size.height < 100.dp || size.width >= size.height * 2
    Box(
        modifier = GlanceModifier.fillMaxSize().tinted(
            if (isBar) R.drawable.widget_pill else R.drawable.widget_background,
            WidgetColors.page,
        ),
    ) {
        when {
            isBar -> Bar(width = size.width, height = size.height)
            else -> Tiles(hasLabels = (size.width - 32.dp) / 2 >= 64.dp && (size.height - 32.dp) / 2 >= 64.dp)
        }
    }
}

@Composable
private fun Bar(width: Dp, height: Dp) {
    val context = LocalContext.current
    val control = minOf(58.dp, height - 8.dp)
    val circle = control - 6.dp
    val showsCircles = width >= 250.dp
    val label = context.getString(R.string.widget_new_note)
    // Glance can't measure text: about 9 dp a letter at 16 sp, more with larger system text.
    val room = width - 24.dp - (if (showsCircles) (circle + 8.dp) * 3 else 0.dp) - 32.dp - 21.dp - 10.dp
    val hasLabel = room >= 9.2.dp * context.resources.configuration.fontScale * label.length
    Row(
        modifier = GlanceModifier.fillMaxSize().padding(horizontal = 12.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Row(
            modifier = GlanceModifier.defaultWeight().height(control)
                .tinted(R.drawable.widget_pill, WidgetColors.inverse)
                .padding(horizontal = 16.dp)
                .clickable(WidgetLinks.newNote(context))
                .semantics { contentDescription = label },
            horizontalAlignment = if (hasLabel) Alignment.Start else Alignment.CenterHorizontally,
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Icon(R.drawable.widget_icon_square_pen, 21.dp, WidgetColors.onInverse)
            if (hasLabel) {
                Spacer(GlanceModifier.width(10.dp))
                Text(label, style = textStyle(WidgetColors.onInverse, 16.sp, FontWeight.Medium), maxLines = 1)
            }
        }
        if (showsCircles) {
            for (start in listOf(Start.Checklist, Start.Photo, Start.Voice)) {
                Spacer(GlanceModifier.width(8.dp))
                Box(
                    modifier = GlanceModifier.size(circle)
                        .tinted(R.drawable.widget_circle, WidgetColors.surface)
                        .clickable(WidgetLinks.newNote(context, start.link)),
                    contentAlignment = Alignment.Center,
                ) {
                    Image(
                        provider = ImageProvider(start.icon),
                        contentDescription = context.getString(start.label),
                        modifier = GlanceModifier.size(22.dp),
                        colorFilter = ColorFilter.tint(WidgetColors.text),
                    )
                }
            }
        }
    }
}

@Composable
private fun Tiles(hasLabels: Boolean) {
    val context = LocalContext.current
    Column(modifier = GlanceModifier.fillMaxSize().padding(12.dp)) {
        Row(modifier = GlanceModifier.defaultWeight().fillMaxWidth()) {
            Tile(Start.Note, WidgetLinks.newNote(context), isMain = true, hasLabels, GlanceModifier.defaultWeight())
            Spacer(GlanceModifier.width(8.dp))
            Tile(Start.Checklist, WidgetLinks.newNote(context, Start.Checklist.link), isMain = false, hasLabels, GlanceModifier.defaultWeight())
        }
        Spacer(GlanceModifier.height(8.dp))
        Row(modifier = GlanceModifier.defaultWeight().fillMaxWidth()) {
            Tile(Start.Photo, WidgetLinks.newNote(context, Start.Photo.link), isMain = false, hasLabels, GlanceModifier.defaultWeight())
            Spacer(GlanceModifier.width(8.dp))
            Tile(Start.Voice, WidgetLinks.newNote(context, Start.Voice.link), isMain = false, hasLabels, GlanceModifier.defaultWeight())
        }
    }
}

@Composable
private fun Tile(start: Start, onClick: Action, isMain: Boolean, hasLabel: Boolean, modifier: GlanceModifier) {
    val context = LocalContext.current
    val fill: ColorProvider = if (isMain) WidgetColors.inverse else WidgetColors.surface
    val ink: ColorProvider = if (isMain) WidgetColors.onInverse else WidgetColors.text
    val label = context.getString(start.label)
    Column(
        modifier = modifier.fillMaxHeight().tinted(R.drawable.widget_tile, fill).clickable(onClick)
            .semantics { contentDescription = label },
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Icon(start.icon, 22.dp, ink)
        if (hasLabel) {
            Spacer(GlanceModifier.height(6.dp))
            Text(label, style = textStyle(ink, 12.5.sp, FontWeight.Medium), maxLines = 1)
        }
    }
}
