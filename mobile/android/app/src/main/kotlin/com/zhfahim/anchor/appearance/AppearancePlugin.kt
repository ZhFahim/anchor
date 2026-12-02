package com.zhfahim.anchor.appearance

import android.app.UiModeManager
import android.content.Context
import android.os.Build
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Tells Android the app's own light or dark choice, so Android's text menu, the launch screen
 * and other system parts drawn for the app match it. Needs Android 12.
 */
class AppearancePlugin : FlutterPlugin, MethodChannel.MethodCallHandler {

    private lateinit var channel: MethodChannel
    private lateinit var context: Context

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, CHANNEL)
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "setThemeMode") return result.notImplemented()
        val nightMode = when (call.arguments as? String) {
            "dark" -> UiModeManager.MODE_NIGHT_YES
            "light" -> UiModeManager.MODE_NIGHT_NO
            else -> UiModeManager.MODE_NIGHT_AUTO
        }
        chosenNightMode = nightMode
        apply(context, nightMode)
        result.success(null)
    }

    companion object {
        private const val CHANNEL = "anchor/appearance"

        /** Touched on the main thread only. Null until the app sends its choice. */
        private var chosenNightMode: Int? = null
        private var appliedNightMode: Int? = null

        /** Applies the app's choice again, after [followSystem]. */
        fun restore(context: Context) {
            chosenNightMode?.let { apply(context, it) }
        }

        /** Follows the phone's light or dark, for screens drawn over other apps. */
        fun followSystem(context: Context) = apply(context, UiModeManager.MODE_NIGHT_AUTO)

        private fun apply(context: Context, nightMode: Int) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || appliedNightMode == nightMode) return
            val manager = context.getSystemService(UiModeManager::class.java) ?: return
            manager.setApplicationNightMode(nightMode)
            appliedNightMode = nightMode
        }
    }
}
