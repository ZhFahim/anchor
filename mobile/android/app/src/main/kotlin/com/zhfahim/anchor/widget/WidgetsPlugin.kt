package com.zhfahim.anchor.widget

import android.content.Context
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** Where the app writes the widgets' snapshot, and their redraw. */
class WidgetsPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {

    private lateinit var channel: MethodChannel
    private lateinit var context: Context

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, CHANNEL)
        channel.setMethodCallHandler(this)
        listeners.add(channel)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
        listeners.remove(channel)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "folder" -> result.success(WidgetStore.root(context).apply { mkdirs() }.absolutePath)
            "reload" -> {
                WidgetStore.reload(context)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    companion object {
        private const val CHANNEL = "anchor/widgets"

        /** Touched on the main thread only. */
        private val listeners = mutableSetOf<MethodChannel>()

        /** Tells a running app that a widget saved a tick. */
        fun actionsChanged() = listeners.forEach { it.invokeMethod("actionsChanged", null) }
    }
}
