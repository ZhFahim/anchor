package com.zhfahim.anchor.textmenu

import android.os.Bundle
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

/** A Flutter screen whose text fields show Android's own text menu. */
abstract class TextMenuFlutterActivity : FlutterActivity() {
    private var textMenu: TextMenu? = null
    private val backLayout by lazy { TextMenuBackLayout(this) }

    override fun setContentView(view: View) {
        backLayout.addView(
            view,
            FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT),
        )
        super.setContentView(backLayout)
    }

    // Not in configureFlutterEngine: the share and widget setup sheets replace it without calling super.
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val engine = flutterEngine ?: return
        textMenu = TextMenu(this, engine.dartExecutor.binaryMessenger).also {
            backLayout.textMenu = it
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        textMenu?.dispose()
        textMenu = null
        backLayout.textMenu = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
