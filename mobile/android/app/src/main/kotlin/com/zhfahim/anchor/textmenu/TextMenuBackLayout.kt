package com.zhfahim.anchor.textmenu

import android.content.Context
import android.view.KeyEvent
import android.widget.FrameLayout

/**
 * Holds the Flutter view so Back reaches the text menu before the keyboard: Back closes the menu
 * and the keyboard stays.
 */
class TextMenuBackLayout(context: Context) : FrameLayout(context) {
    var textMenu: TextMenu? = null
    private var isTrackingBack = false

    override fun dispatchKeyEventPreIme(event: KeyEvent): Boolean {
        if (event.keyCode == KeyEvent.KEYCODE_BACK) {
            if (event.action == KeyEvent.ACTION_DOWN && event.repeatCount == 0 && textMenu?.isShowing == true) {
                isTrackingBack = true
                return true
            }
            if (event.action == KeyEvent.ACTION_UP && isTrackingBack) {
                isTrackingBack = false
                if (!event.isCanceled) textMenu?.handleBack()
                return true
            }
        }
        return super.dispatchKeyEventPreIme(event)
    }
}
