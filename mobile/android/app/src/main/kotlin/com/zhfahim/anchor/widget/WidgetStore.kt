package com.zhfahim.anchor.widget

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.Looper
import androidx.glance.appwidget.GlanceAppWidgetManager
import androidx.glance.appwidget.updateAll
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.launch
import org.json.JSONObject
import java.io.File
import java.util.UUID

/**
 * The folder the app shares with the widgets: `snapshot.json` the app
 * writes, and `actions/` with the ticks the widgets save for it.
 */
object WidgetStore {
    private val state = MutableStateFlow<WidgetSnapshot?>(null)
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Default)
    private val lock = Any()

    /** Null until the app has written a snapshot. */
    val snapshot: StateFlow<WidgetSnapshot?> = state

    fun root(context: Context) = File(context.filesDir, "widgets")

    private fun snapshotFile(context: Context) = File(root(context), "snapshot.json")

    fun load(context: Context) {
        state.value = read(context)
    }

    private fun read(context: Context): WidgetSnapshot? = synchronized(lock) {
        val file = snapshotFile(context)
        if (!file.exists()) return null
        return try {
            WidgetSnapshot.parse(file.readText())
        } catch (_: Exception) {
            null
        }
    }

    /** Reads the snapshot again and redraws every placed widget. */
    fun reload(context: Context) {
        val app = context.applicationContext
        scope.launch {
            load(app)
            redrawAll(app)
        }
    }

    suspend fun redrawAll(context: Context) {
        NotesWidget().updateAll(context)
        NoteWidget().updateAll(context)
        CaptureWidget().updateAll(context)
        RemindersWidget().updateAll(context)
        ReminderWake.update(context, state.value)
    }

    /** Saves a tick for the app to apply, and shows it on the widgets at once. */
    fun saveTick(context: Context, noteId: String, index: Int, text: String, isDone: Boolean) {
        synchronized(lock) {
            val actions = File(root(context), "actions").apply { mkdirs() }
            val action = JSONObject()
                .put("type", "check")
                .put("noteId", noteId)
                .put("index", index)
                .put("text", text)
                .put("done", isDone)
            writeAtomically(
                File(actions, "${System.currentTimeMillis()}-${UUID.randomUUID().toString().take(8)}.json"),
                action.toString(),
            )

            val file = snapshotFile(context)
            if (file.exists()) {
                try {
                    val root = JSONObject(file.readText())
                    val notes = root.optJSONArray("notes")
                    for (n in 0 until (notes?.length() ?: 0)) {
                        val note = notes!!.getJSONObject(n)
                        if (note.optString("id") != noteId) continue
                        val lines = note.optJSONArray("lines") ?: break
                        for (l in 0 until lines.length()) {
                            val line = lines.getJSONObject(l)
                            if (line.optString("k") != "check" || line.optInt("i", -1) != index) continue
                            if (line.optBoolean("d") == isDone) break
                            line.put("d", isDone)
                            note.put("open", note.optInt("open") + if (isDone) -1 else 1)
                            note.put("checked", note.optInt("checked") + if (isDone) 1 else -1)
                            writeAtomically(file, root.toString())
                            break
                        }
                        break
                    }
                } catch (_: Exception) {
                    // The app writes a fresh snapshot after it applies the tick.
                }
            }
        }
        load(context)
        Handler(Looper.getMainLooper()).post { WidgetsPlugin.actionsChanged() }
    }

    private fun writeAtomically(file: File, text: String) {
        val temporary = File(file.parentFile, ".${file.name}.widget.tmp")
        temporary.writeText(text)
        temporary.renameTo(file)
    }
}

/** Wakes the Reminders widget as each reminder rings and at midnight. */
object ReminderWake {
    /** Sets the next wake while a Reminders widget is placed, and clears it once none is. */
    suspend fun update(context: Context, snapshot: WidgetSnapshot?) {
        if (GlanceAppWidgetManager(context).getGlanceIds(RemindersWidget::class.java).isEmpty()) {
            context.getSystemService(AlarmManager::class.java)?.cancel(wake(context))
        } else {
            schedule(context, snapshot)
        }
    }

    fun schedule(context: Context, snapshot: WidgetSnapshot?) {
        val alarms = context.getSystemService(AlarmManager::class.java) ?: return
        val wake = wake(context)
        val now = System.currentTimeMillis()
        val next = snapshot?.reminders?.map { it.at }?.filter { it > now }?.minOrNull()
        val midnight = java.util.Calendar.getInstance().apply {
            add(java.util.Calendar.DAY_OF_YEAR, 1)
            set(java.util.Calendar.HOUR_OF_DAY, 0)
            set(java.util.Calendar.MINUTE, 0)
            set(java.util.Calendar.SECOND, 1)
        }.timeInMillis
        val at = minOf(next?.plus(1000) ?: midnight, midnight)
        // Exact where the app may set exact alarms; otherwise within ten minutes.
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || alarms.canScheduleExactAlarms()) {
            alarms.setExact(AlarmManager.RTC, at, wake)
        } else {
            alarms.setWindow(AlarmManager.RTC, at, 10 * 60 * 1000L, wake)
        }
    }

    private fun wake(context: Context) = PendingIntent.getBroadcast(
        context,
        0,
        Intent(context, RemindersWidgetReceiver::class.java).setAction(RemindersWidgetReceiver.ACTION_WAKE),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )
}
