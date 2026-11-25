// Generated from design/tokens by design/build/build.mjs. Do not edit by hand.

package com.zhfahim.anchor.widget

import com.zhfahim.anchor.R

/** A note color as color resources, each with a light and a dark value. */
data class NotePalette(val bg: Int, val border: Int, val muted: Int, val surface: Int)

object NotePalettes {
    private val paper = NotePalette(R.color.widget_note_paper_bg, R.color.widget_note_paper_border, R.color.widget_note_paper_muted, R.color.widget_note_paper_surface)
    private val slate = NotePalette(R.color.widget_note_slate_bg, R.color.widget_note_slate_border, R.color.widget_note_slate_muted, R.color.widget_note_slate_surface)
    private val red = NotePalette(R.color.widget_note_red_bg, R.color.widget_note_red_border, R.color.widget_note_red_muted, R.color.widget_note_red_surface)
    private val orange = NotePalette(R.color.widget_note_orange_bg, R.color.widget_note_orange_border, R.color.widget_note_orange_muted, R.color.widget_note_orange_surface)
    private val yellow = NotePalette(R.color.widget_note_yellow_bg, R.color.widget_note_yellow_border, R.color.widget_note_yellow_muted, R.color.widget_note_yellow_surface)
    private val green = NotePalette(R.color.widget_note_green_bg, R.color.widget_note_green_border, R.color.widget_note_green_muted, R.color.widget_note_green_surface)
    private val teal = NotePalette(R.color.widget_note_teal_bg, R.color.widget_note_teal_border, R.color.widget_note_teal_muted, R.color.widget_note_teal_surface)
    private val blue = NotePalette(R.color.widget_note_blue_bg, R.color.widget_note_blue_border, R.color.widget_note_blue_muted, R.color.widget_note_blue_surface)
    private val darkBlue = NotePalette(R.color.widget_note_dark_blue_bg, R.color.widget_note_dark_blue_border, R.color.widget_note_dark_blue_muted, R.color.widget_note_dark_blue_surface)
    private val purple = NotePalette(R.color.widget_note_purple_bg, R.color.widget_note_purple_border, R.color.widget_note_purple_muted, R.color.widget_note_purple_surface)
    private val pink = NotePalette(R.color.widget_note_pink_bg, R.color.widget_note_pink_border, R.color.widget_note_pink_muted, R.color.widget_note_pink_surface)
    private val brown = NotePalette(R.color.widget_note_brown_bg, R.color.widget_note_brown_border, R.color.widget_note_brown_muted, R.color.widget_note_brown_surface)
    private val none = NotePalette(R.color.widget_note_none_bg, R.color.widget_note_none_border, R.color.widget_note_none_muted, R.color.widget_note_none_surface)

    fun of(name: String?): NotePalette = when (name) {
        "paper" -> paper
        "slate" -> slate
        "red" -> red
        "orange" -> orange
        "yellow" -> yellow
        "green" -> green
        "teal" -> teal
        "blue" -> blue
        "dark_blue" -> darkBlue
        "purple" -> purple
        "pink" -> pink
        "brown" -> brown
        "none" -> none
        else -> none
    }
}
