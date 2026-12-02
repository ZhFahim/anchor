package com.zhfahim.anchor

import android.content.Intent
import android.content.pm.ActivityInfo
import android.content.res.Configuration
import android.os.Build
import android.os.Bundle
import com.zhfahim.anchor.appearance.AppearancePlugin
import com.zhfahim.anchor.language.LanguageSettingsPlugin
import com.zhfahim.anchor.photos.PhotoConverterPlugin
import com.zhfahim.anchor.share.ShareFolderPlugin
import com.zhfahim.anchor.textmenu.TextMenuFlutterActivity
import com.zhfahim.anchor.widget.WidgetStore
import com.zhfahim.anchor.widget.WidgetsPlugin
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : TextMenuFlutterActivity() {
    private var lastConfiguration: Configuration? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        // A widget's link opens once. Android brings back a killed app, or one reopened from Recents, with the
        // intent that first started it, which would start that recording or new note again.
        val isRestored = savedInstanceState != null || (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY) != 0
        if (isRestored && intent.action == HomeWidgetLaunchIntent.HOME_WIDGET_LAUNCH_ACTION) {
            intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER).setClass(this, MainActivity::class.java)
        }
        super.onCreate(savedInstanceState)
        lastConfiguration = Configuration(resources.configuration)
        preferFastestRefreshRate()
    }

    override fun onResume() {
        super.onResume()
        AppearancePlugin.restore(this)
    }

    // Widgets draw their words and, before Android 12, their colors when they update.
    override fun onConfigurationChanged(newConfig: Configuration) {
        val changes = lastConfiguration?.diff(newConfig) ?: 0
        lastConfiguration = Configuration(newConfig)
        super.onConfigurationChanged(newConfig)
        if (changes and (ActivityInfo.CONFIG_LOCALE or ActivityInfo.CONFIG_UI_MODE) != 0) WidgetStore.reload(this)
    }

    // SystemNavigator.pop moves the app to the background.
    override fun popSystemNavigator(): Boolean = moveTaskToBack(true)

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngine.plugins.add(PhotoConverterPlugin())
        flutterEngine.plugins.add(LanguageSettingsPlugin())
        flutterEngine.plugins.add(AppearancePlugin())
        flutterEngine.plugins.add(ShareFolderPlugin(listens = true))
        flutterEngine.plugins.add(WidgetsPlugin())
    }

    private fun preferFastestRefreshRate() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return
        @Suppress("DEPRECATION")
        val display = (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) display else windowManager.defaultDisplay)
            ?: return
        val current = display.mode
        val fastest = display.supportedModes
            .filter { it.physicalWidth == current.physicalWidth && it.physicalHeight == current.physicalHeight }
            .maxByOrNull { it.refreshRate } ?: return
        window.attributes = window.attributes.apply { preferredDisplayModeId = fastest.modeId }
    }
}
