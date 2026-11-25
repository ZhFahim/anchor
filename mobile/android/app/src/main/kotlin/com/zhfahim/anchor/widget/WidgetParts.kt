package com.zhfahim.anchor.widget

import androidx.annotation.DrawableRes
import androidx.compose.runtime.Composable
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.ColorFilter
import androidx.glance.GlanceModifier
import androidx.glance.Image
import androidx.glance.ImageProvider
import androidx.glance.LocalContext
import androidx.glance.LocalSize
import androidx.glance.action.Action
import androidx.glance.action.clickable
import androidx.glance.background
import androidx.glance.layout.Alignment
import androidx.glance.layout.Box
import androidx.glance.layout.Column
import androidx.glance.layout.ContentScale
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.fillMaxWidth
import androidx.glance.layout.height
import androidx.glance.layout.padding
import androidx.glance.layout.size
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextAlign
import androidx.glance.text.TextDecoration
import androidx.glance.text.TextStyle
import androidx.glance.unit.ColorProvider
import com.zhfahim.anchor.R

/** The app's colors as resources, so each follows the phone's light or dark mode. */
object WidgetColors {
    val page = ColorProvider(R.color.widget_page)
    val surface = ColorProvider(R.color.widget_surface)
    val text = ColorProvider(R.color.widget_text)
    val muted = ColorProvider(R.color.widget_muted)
    val border = ColorProvider(R.color.widget_border)
    val subtle = ColorProvider(R.color.widget_subtle)
    val inverse = ColorProvider(R.color.widget_inverse)
    val onInverse = ColorProvider(R.color.widget_on_inverse)
    val accent = ColorProvider(R.color.widget_accent)
    val checkMark = ColorProvider(R.color.widget_check_mark)
}

fun NotePalette.bgColor() = ColorProvider(bg)
fun NotePalette.borderColor() = ColorProvider(border)
fun NotePalette.mutedColor() = ColorProvider(muted)
fun NotePalette.surfaceColor() = ColorProvider(surface)

fun textStyle(
    color: ColorProvider,
    size: TextUnit,
    weight: FontWeight = FontWeight.Normal,
    isStruck: Boolean = false,
    align: TextAlign? = null,
) = TextStyle(
    color = color,
    fontSize = size,
    fontWeight = weight,
    textDecoration = if (isStruck) TextDecoration.LineThrough else null,
    textAlign = align,
)

/** A white drawing tinted to [color]. */
fun GlanceModifier.tinted(@DrawableRes shape: Int, color: ColorProvider) =
    background(ImageProvider(shape), ContentScale.FillBounds, ColorFilter.tint(color))

@Composable
fun Icon(@DrawableRes icon: Int, size: Dp, color: ColorProvider, modifier: GlanceModifier = GlanceModifier) {
    Image(
        provider = ImageProvider(icon),
        contentDescription = null,
        modifier = modifier.size(size),
        colorFilter = ColorFilter.tint(color),
    )
}

/** A note in its own color: an edge-colored shape with the note's color 1dp inside it. */
@Composable
fun NoteCard(
    palette: NotePalette,
    onClick: Action,
    modifier: GlanceModifier = GlanceModifier,
    isFixedHeight: Boolean = false,
    content: @Composable () -> Unit,
) {
    val inner = if (isFixedHeight) GlanceModifier.fillMaxSize() else GlanceModifier.fillMaxWidth()
    Box(modifier = modifier.tinted(R.drawable.widget_card, palette.borderColor()).padding(1.dp).clickable(onClick)) {
        Box(modifier = inner.tinted(R.drawable.widget_card_inner, palette.bgColor())) {
            content()
        }
    }
}

/** An outline is the edge color with [inside] drawn over it; outline drawings fill when tinted. */
@Composable
fun CheckBox(isDone: Boolean, size: Dp, edge: ColorProvider, inside: ColorProvider) {
    val isSmall = size < 14.dp
    Box(
        modifier = GlanceModifier.size(size)
            .tinted(if (isSmall) R.drawable.widget_box_small else R.drawable.widget_box, if (isDone) WidgetColors.accent else edge)
            .padding(size * 0.09f),
        contentAlignment = Alignment.Center,
    ) {
        if (isDone) {
            Icon(R.drawable.widget_icon_check_bold, size * 0.6f, WidgetColors.checkMark)
        } else {
            Box(
                modifier = GlanceModifier.fillMaxSize()
                    .tinted(if (isSmall) R.drawable.widget_box_small_inner else R.drawable.widget_box_inner, inside),
            ) {}
        }
    }
}

/** The dark round + that starts a note or adds an item. */
@Composable
fun PlusButton(size: Dp, onClick: Action, label: String) {
    Box(
        modifier = GlanceModifier.size(size).tinted(R.drawable.widget_circle, WidgetColors.inverse).clickable(onClick),
        contentAlignment = Alignment.Center,
    ) {
        Image(
            provider = ImageProvider(R.drawable.widget_icon_plus),
            contentDescription = label,
            modifier = GlanceModifier.size(size * 0.53f),
            colorFilter = ColorFilter.tint(WidgetColors.onInverse),
        )
    }
}

/** Signed out, nothing yet, or a note that is gone. */
@Composable
fun Message(
    @DrawableRes icon: Int,
    title: String,
    text: String?,
    modifier: GlanceModifier = GlanceModifier.fillMaxSize(),
    palette: NotePalette? = null,
    action: Pair<String, Action>? = null,
    showsIcon: Boolean = true,
) {
    val muted = palette?.mutedColor() ?: WidgetColors.muted
    val height = LocalSize.current.height
    val isShort = height < 140.dp
    Column(
        modifier = modifier.padding(horizontal = if (isShort) 14.dp else 20.dp, vertical = if (isShort) 6.dp else 12.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalAlignment = Alignment.CenterVertically,
    ) {
        if (showsIcon && height >= 170.dp) {
            Box(
                modifier = GlanceModifier.size(36.dp).tinted(R.drawable.widget_circle, palette?.surfaceColor() ?: WidgetColors.subtle),
                contentAlignment = Alignment.Center,
            ) {
                Icon(icon, 18.dp, muted)
            }
            Spacer(GlanceModifier.height(10.dp))
        }
        Text(title, style = textStyle(WidgetColors.text, 14.5.sp, FontWeight.Medium, align = TextAlign.Center))
        if (text != null) {
            Spacer(GlanceModifier.height(4.dp))
            Text(text, style = textStyle(muted, 12.5.sp, align = TextAlign.Center))
        }
        if (action != null) {
            Spacer(GlanceModifier.height(if (isShort) 8.dp else 12.dp))
            Box(
                modifier = GlanceModifier.height(32.dp)
                    .tinted(R.drawable.widget_pill, WidgetColors.inverse)
                    .padding(horizontal = 16.dp)
                    .clickable(action.second),
                contentAlignment = Alignment.Center,
            ) {
                Text(action.first, style = textStyle(WidgetColors.onInverse, 13.sp, FontWeight.Medium))
            }
        }
    }
}

/** Signed out, or not loaded: the app hasn't run since it was installed or updated. */
@Composable
fun SignedOutMessage(isLoaded: Boolean, modifier: GlanceModifier = GlanceModifier.fillMaxSize()) {
    val context = LocalContext.current
    Message(
        icon = if (isLoaded) R.drawable.widget_icon_log_in else R.drawable.widget_icon_notebook_pen,
        title = context.getString(if (isLoaded) R.string.widget_signed_out else R.string.widget_not_loaded),
        text = null,
        modifier = modifier,
        action = context.getString(R.string.widget_open_app) to WidgetLinks.open(context),
    )
}
