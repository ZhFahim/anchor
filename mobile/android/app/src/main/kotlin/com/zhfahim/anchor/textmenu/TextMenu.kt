package com.zhfahim.anchor.textmenu

import android.app.Activity
import android.app.ActivityOptions
import android.app.RemoteAction
import android.graphics.Rect
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.view.ActionMode
import android.view.Menu
import android.view.MenuItem
import android.view.View
import android.view.textclassifier.TextClassification
import android.view.textclassifier.TextClassificationManager
import android.view.textclassifier.TextSelection
import android.window.OnBackInvokedCallback
import android.window.OnBackInvokedDispatcher
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

/**
 * Android's floating text menu over Flutter's text: the items Flutter sends, Android's action for
 * what is selected (Call for a phone number), and a wider selection for a word that is part of one.
 */
class TextMenu(
    private val activity: Activity,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler {
    private data class Item(val index: Int, val title: String, val kind: String)

    /** The selection with some text around it, which helps Android recognize it. */
    private data class Selected(val context: String, val start: Int, val end: Int)

    private val channel = MethodChannel(messenger, CHANNEL)
    private val mainHandler = Handler(Looper.getMainLooper())
    private val classifierThread = Executors.newSingleThreadExecutor()

    private var actionMode: ActionMode? = null
    private var menuId = 0
    private var items: List<Item> = emptyList()
    private val contentRect = Rect()
    private var selected: Selected? = null
    private var assistActions: List<RemoteAction> = emptyList()
    private var isFinishingFromFlutter = false
    private var isClosingForBack = false
    private var backCallback: Any? = null

    val isShowing: Boolean
        get() = actionMode != null

    init {
        channel.setMethodCallHandler(this)
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        hide()
        classifierThread.shutdownNow()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "show" -> {
                show(call)
                result.success(null)
            }
            "hide" -> {
                hide()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun show(call: MethodCall) {
        val id = call.argument<Int>("menuId") ?: return
        menuId = id
        contentRect.set(
            call.argument<Double>("left")?.toInt() ?: 0,
            call.argument<Double>("top")?.toInt() ?: 0,
            call.argument<Double>("right")?.toInt() ?: 0,
            call.argument<Double>("bottom")?.toInt() ?: 0,
        )
        val newItems = call.argument<List<Map<String, Any>>>("items").orEmpty().mapIndexed { index, raw ->
            Item(index, raw["title"] as String, raw["kind"] as String)
        }
        val isItemsChanged = newItems != items
        items = newItems
        val target = call.argument<String>("context")?.let {
            Selected(it, call.argument<Int>("contextStart") ?: 0, call.argument<Int>("contextEnd") ?: 0)
        }
        val shouldSuggest = call.argument<Boolean>("shouldSuggest") == true

        val current = actionMode
        if (current != null && !shouldSuggest && target == selected) {
            if (isItemsChanged) current.invalidate()
            current.invalidateContentRect()
            return
        }
        prepare(id, target, shouldSuggest)
    }

    /**
     * Asks Android about the selection off the main thread before the menu opens: first a wider
     * selection for a new one-word selection, then the actions.
     */
    private fun prepare(id: Int, target: Selected?, shouldSuggest: Boolean) {
        val manager = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            activity.getSystemService(TextClassificationManager::class.java)
        } else {
            null
        }
        if (manager == null || target == null || target.start >= target.end || target.end > target.context.length) {
            open(target, emptyList())
            return
        }
        classifierThread.execute {
            val classifier = manager.textClassifier
            if (shouldSuggest) {
                val suggestion = try {
                    classifier.suggestSelection(
                        TextSelection.Request.Builder(target.context, target.start, target.end).build(),
                    )
                } catch (error: Exception) {
                    null
                }
                if (suggestion != null) {
                    val start = suggestion.selectionStartIndex
                    val end = suggestion.selectionEndIndex
                    val isWider = start <= target.start && end >= target.end &&
                        end - start > target.end - target.start
                    if (isWider) {
                        mainHandler.post {
                            if (menuId != id) return@post
                            channel.invokeMethod(
                                "onSmartSelection",
                                mapOf("menuId" to id, "start" to start, "end" to end),
                            )
                        }
                        return@execute
                    }
                }
            }
            val actions = try {
                classifier.classifyText(
                    TextClassification.Request.Builder(target.context, target.start, target.end).build(),
                ).actions
            } catch (error: Exception) {
                emptyList()
            }
            mainHandler.post {
                if (menuId == id) open(target, actions)
            }
        }
    }

    private fun open(target: Selected?, actions: List<RemoteAction>) {
        selected = target
        assistActions = actions
        val current = actionMode
        if (current != null) {
            current.invalidate()
            current.invalidateContentRect()
            return
        }
        val view = activity.findViewById<View>(FlutterActivity.FLUTTER_VIEW_ID) ?: return
        actionMode = view.startActionMode(callback, ActionMode.TYPE_FLOATING)
        if (actionMode != null) registerBack()
    }

    private fun hide() {
        menuId = -1
        val current = actionMode ?: return
        isFinishingFromFlutter = true
        current.finish()
        isFinishingFromFlutter = false
    }

    /** Closes the menu for Back, which also drops the selection. */
    fun handleBack(): Boolean {
        val current = actionMode ?: return false
        isClosingForBack = true
        current.finish()
        isClosingForBack = false
        return true
    }

    // A Back gesture without a key event, from Android 14.
    private fun registerBack() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU || backCallback != null) return
        val callback = OnBackInvokedCallback { handleBack() }
        activity.onBackInvokedDispatcher.registerOnBackInvokedCallback(
            OnBackInvokedDispatcher.PRIORITY_OVERLAY,
            callback,
        )
        backCallback = callback
    }

    private fun unregisterBack() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return
        val callback = backCallback as? OnBackInvokedCallback ?: return
        activity.onBackInvokedDispatcher.unregisterOnBackInvokedCallback(callback)
        backCallback = null
    }

    private fun order(kind: String, index: Int): Int = when (kind) {
        "cut" -> 4
        "copy" -> 5
        "paste" -> 6
        "share" -> 7
        "selectAll" -> 8
        else -> 100 + index
    }

    private fun systemId(kind: String): Int? = when (kind) {
        "cut" -> android.R.id.cut
        "copy" -> android.R.id.copy
        "paste" -> android.R.id.paste
        "selectAll" -> android.R.id.selectAll
        "share" -> android.R.id.shareText
        else -> null
    }

    private val callback = object : ActionMode.Callback2() {
        override fun onCreateActionMode(mode: ActionMode, menu: Menu): Boolean = true

        override fun onPrepareActionMode(mode: ActionMode, menu: Menu): Boolean {
            menu.clear()
            assistActions.forEachIndexed { index, action ->
                val isPrimary = index == 0
                val item = menu.add(
                    Menu.NONE,
                    if (isPrimary) android.R.id.textAssist else Menu.NONE,
                    if (isPrimary) 0 else 50 + index,
                    action.title,
                )
                if (isPrimary) {
                    item.icon = action.icon.loadDrawable(activity)
                    item.setShowAsAction(MenuItem.SHOW_AS_ACTION_ALWAYS)
                } else {
                    item.setShowAsAction(MenuItem.SHOW_AS_ACTION_NEVER)
                }
                item.setOnMenuItemClickListener {
                    sendAssist(action)
                    mode.finish()
                    true
                }
            }
            for (entry in items) {
                val id = systemId(entry.kind) ?: (Menu.FIRST + entry.index)
                val showAs = when (entry.kind) {
                    "cut", "copy", "paste" -> MenuItem.SHOW_AS_ACTION_ALWAYS
                    "share", "selectAll" -> MenuItem.SHOW_AS_ACTION_IF_ROOM
                    else -> MenuItem.SHOW_AS_ACTION_NEVER
                }
                val item = menu.add(Menu.NONE, id, order(entry.kind, entry.index), entry.title)
                item.setShowAsAction(showAs)
                item.setOnMenuItemClickListener {
                    // The menu on screen can be older than [items]. Same place first, as two apps
                    // can name their actions alike.
                    val isSame = { other: Item -> other.kind == entry.kind && other.title == entry.title }
                    (items.getOrNull(entry.index)?.takeIf(isSame) ?: items.firstOrNull(isSame))?.let {
                        channel.invokeMethod(
                            "onItemClicked",
                            mapOf("menuId" to menuId, "index" to it.index),
                        )
                    }
                    true
                }
            }
            return true
        }

        override fun onActionItemClicked(mode: ActionMode, item: MenuItem): Boolean = false

        override fun onDestroyActionMode(mode: ActionMode) {
            if (actionMode !== mode) return
            actionMode = null
            unregisterBack()
            if (!isFinishingFromFlutter) {
                channel.invokeMethod(
                    "onSystemHide",
                    mapOf("menuId" to menuId, "isBack" to isClosingForBack),
                )
            }
        }

        override fun onGetContentRect(mode: ActionMode, view: View, outRect: Rect) {
            outRect.set(contentRect)
        }
    }

    private fun sendAssist(action: RemoteAction) {
        try {
            when {
                Build.VERSION.SDK_INT >= Build.VERSION_CODES.BAKLAVA -> action.actionIntent.send(
                    activity, 0, null, null, null, null,
                    ActivityOptions.makeBasic().setPendingIntentBackgroundActivityStartMode(
                        ActivityOptions.MODE_BACKGROUND_ACTIVITY_START_ALLOW_IF_VISIBLE,
                    ).toBundle(),
                )
                Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE -> action.actionIntent.send(
                    activity, 0, null, null, null, null,
                    @Suppress("DEPRECATION")
                    ActivityOptions.makeBasic().setPendingIntentBackgroundActivityStartMode(
                        ActivityOptions.MODE_BACKGROUND_ACTIVITY_START_ALLOWED,
                    ).toBundle(),
                )
                else -> action.actionIntent.send()
            }
        } catch (error: Exception) {
            // The app that offered the action is gone.
        }
    }

    private companion object {
        const val CHANNEL = "anchor/text_menu"
    }
}
