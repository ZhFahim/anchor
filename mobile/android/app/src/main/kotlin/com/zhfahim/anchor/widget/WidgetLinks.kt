package com.zhfahim.anchor.widget

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import androidx.glance.action.Action
import androidx.glance.appwidget.action.actionStartActivity
import com.zhfahim.anchor.MainActivity
import es.antonborri.home_widget.HomeWidgetLaunchIntent

/** `anchorwidget://` links the app opens; see lib/features/home_widget/domain/widget_links.dart. */
object WidgetLinks {
    fun open(context: Context): Action = start(context, "anchorwidget://open")

    fun note(context: Context, id: String): Action = start(context, "anchorwidget://note/${Uri.encode(id)}")

    fun addItem(context: Context, id: String): Action =
        start(context, "anchorwidget://note/${Uri.encode(id)}?add=item")

    /** A note from a widget showing one tag starts with that tag. */
    fun newNote(context: Context, start: String? = null, tag: String? = null): Action {
        val query = listOfNotNull(start?.let { "start=$it" }, tag?.let { "tag=${Uri.encode(it)}" })
        return start(context, "anchorwidget://note/new" + if (query.isEmpty()) "" else query.joinToString("&", "?"))
    }

    fun tag(context: Context, id: String): Action =
        start(context, "anchorwidget://notes?show=tag&tag=${Uri.encode(id)}")

    /** The sheet that picks what a placed widget shows. */
    fun setup(context: Context, appWidgetId: Int): Action = actionStartActivity(
        Intent(context, WidgetSetupActivity::class.java)
            .putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK)
            .setData(Uri.parse("anchorwidget://setup/$appWidgetId")),
    )

    /**
     * home_widget reads the launch target from the intent's data. Taps in a list go through Glance's trampoline
     * activity, which lands on top of a running app: the flags hand the link to that app instead of a second one.
     */
    private fun start(context: Context, uri: String): Action = actionStartActivity(
        Intent(context, MainActivity::class.java)
            .setAction(HomeWidgetLaunchIntent.HOME_WIDGET_LAUNCH_ACTION)
            .setData(Uri.parse(uri))
            .addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP),
    )
}
