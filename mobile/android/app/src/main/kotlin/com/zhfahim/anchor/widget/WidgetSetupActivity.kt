package com.zhfahim.anchor.widget

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.os.Build
import android.os.Bundle
import androidx.glance.appwidget.GlanceAppWidgetManager
import androidx.glance.appwidget.state.getAppWidgetState
import androidx.glance.appwidget.state.updateAppWidgetState
import androidx.glance.state.PreferencesGlanceStateDefinition
import com.zhfahim.anchor.appearance.AppearancePlugin
import com.zhfahim.anchor.share.ShareFolderPlugin
import com.zhfahim.anchor.textmenu.TextMenuFlutterActivity
import io.flutter.embedding.android.FlutterActivityLaunchConfigs.BackgroundMode
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch

/**
 * The sheet that picks what a Notes or Note widget shows, drawn by Flutter
 * over the home screen. It reads only the snapshot.
 */
class WidgetSetupActivity : TextMenuFlutterActivity() {

    private val scope = MainScope()
    private var appWidgetId = AppWidgetManager.INVALID_APPWIDGET_ID
    private var channel: MethodChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        AppearancePlugin.followSystem(this)
        appWidgetId = intent.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID)
        // Backing out of a new widget's sheet leaves the widget unplaced.
        setResult(Activity.RESULT_CANCELED, resultIntent())
        super.onCreate(savedInstanceState)
        // Anyone may start this screen, so it answers only for this app's own widgets.
        val provider = AppWidgetManager.getInstance(this).getAppWidgetInfo(appWidgetId)?.provider
        if (provider?.packageName != packageName) finish()
    }

    override fun getDartEntrypointFunctionName() = "widgetSetupMain"

    override fun getBackgroundMode() = BackgroundMode.transparent

    // Only the plugins the sheet uses; the share folder holds the app's theme and density.
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        flutterEngine.plugins.add(WidgetsPlugin())
        flutterEngine.plugins.add(ShareFolderPlugin(listens = false))
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "load" -> scope.launch { result.success(load()) }
                    "save" -> scope.launch {
                        save(call.argument<String>("show"), call.argument<String>("tagId"), call.argument<String>("noteId"))
                        result.success(null)
                        close()
                    }
                    "close" -> {
                        result.success(null)
                        close()
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    private fun kind(): String {
        val provider = AppWidgetManager.getInstance(this).getAppWidgetInfo(appWidgetId)?.provider?.className
        return if (provider == NoteWidgetReceiver::class.java.name) "note" else "notes"
    }

    private suspend fun load(): Map<String, Any?> {
        val glanceId = GlanceAppWidgetManager(this).getGlanceIdBy(appWidgetId)
        val settings = getAppWidgetState(this, PreferencesGlanceStateDefinition, glanceId)
        return mapOf(
            "kind" to kind(),
            "show" to settings[WidgetSettings.show],
            "tagId" to settings[WidgetSettings.tagId],
            "noteId" to settings[WidgetSettings.noteId],
        )
    }

    private suspend fun save(show: String?, tagId: String?, noteId: String?) {
        val glanceId = GlanceAppWidgetManager(this).getGlanceIdBy(appWidgetId)
        updateAppWidgetState(this, glanceId) { settings ->
            if (show != null) settings[WidgetSettings.show] = show else settings.remove(WidgetSettings.show)
            if (tagId != null) settings[WidgetSettings.tagId] = tagId else settings.remove(WidgetSettings.tagId)
            if (noteId != null) settings[WidgetSettings.noteId] = noteId
        }
        if (kind() == "note") NoteWidget().update(this, glanceId) else NotesWidget().update(this, glanceId)
        setResult(Activity.RESULT_OK, resultIntent())
    }

    private fun resultIntent() = Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)

    private fun close() {
        finish()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            overrideActivityTransition(Activity.OVERRIDE_TRANSITION_CLOSE, 0, 0)
        } else {
            @Suppress("DEPRECATION")
            overridePendingTransition(0, 0)
        }
    }

    override fun onDestroy() {
        channel?.setMethodCallHandler(null)
        scope.cancel()
        super.onDestroy()
    }

    private companion object {
        const val CHANNEL = "anchor/widget_setup"
    }
}
