package app.firka.naplo.glance

import android.content.Context
import androidx.datastore.preferences.core.longPreferencesKey
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.GlanceAppWidgetManager
import androidx.glance.appwidget.state.updateAppWidgetState
import app.firka.naplo.model.Colors
import org.json.JSONObject
import java.io.File
import java.time.LocalDate

// Bumped on every refresh. A Glance widget only redraws when its state
// changes, and every redraw reads widget_state.json again.
val DATA_VERSION = longPreferencesKey("data_version")

// What the app writes to widget_state.json, see lib/data/widget.dart
class WidgetData(
    val colors: Colors,
    val lessons: List<WidgetLesson>,
    val name: String,
    val language: String,
    val strings: JSONObject,
    val displayDate: LocalDate?,
) {
    fun text(key: String, fallback: String): String = strings.optString(key, fallback)

    companion object {
        fun load(context: Context): WidgetData? = try {
            val file = File(File(context.applicationContext.dataDir, "app_flutter"), "widget_state.json")
            if (!file.exists()) {
                null
            } else {
                val json = JSONObject(file.readText(Charsets.UTF_8))
                val timetable = json.getJSONArray("timetable")
                WidgetData(
                    colors = Colors(json),
                    lessons = (0 until timetable.length())
                        .map { WidgetLesson(timetable.getJSONObject(it)) }
                        .sortedBy { it.start },
                    name = json.optString("name", ""),
                    language = json.optString("language", "hu"),
                    strings = json.optJSONObject("strings") ?: JSONObject(),
                    displayDate = json.optString("displayDate", "").takeIf { it.isNotEmpty() }
                        ?.let { runCatching { LocalDate.parse(it) }.getOrNull() },
                )
            }
        } catch (e: Throwable) {
            android.util.Log.e("FirkaWidget", "could not read widget_state.json", e)
            null
        }
    }
}

// Redraws every placed widget of this kind with the newest data
suspend fun refreshAll(context: Context, widget: GlanceAppWidget) {
    val manager = GlanceAppWidgetManager(context)
    for (id in manager.getGlanceIds(widget.javaClass)) {
        updateAppWidgetState(context, id) { it[DATA_VERSION] = System.currentTimeMillis() }
        widget.update(context, id)
    }
}

// Sets (or with a null time, cancels) the one alarm a kind of widget keeps for
// its next change. A plain AlarmManager alarm: unlike setAlarmClock it shows
// nowhere, not in the status bar nor on the lock screen.
// A wake-up alarm for changes that must be on time even with the screen off,
// otherwise one that waits until the phone is awake anyway.
fun scheduleWidgetRefresh(
    context: android.content.Context,
    receiver: Class<*>,
    action: String,
    at: java.time.LocalDateTime?,
    wake: Boolean = true,
) {
    val alarms = context.getSystemService(android.app.AlarmManager::class.java) ?: return
    val intent = android.app.PendingIntent.getBroadcast(
        context,
        receiver.name.hashCode(),
        android.content.Intent(context, receiver).setAction(action),
        android.app.PendingIntent.FLAG_UPDATE_CURRENT or android.app.PendingIntent.FLAG_IMMUTABLE,
    )
    if (at == null) {
        alarms.cancel(intent)
        return
    }
    val millis = at.atZone(java.time.ZoneId.systemDefault()).toInstant().toEpochMilli()
    val type = if (wake) android.app.AlarmManager.RTC_WAKEUP else android.app.AlarmManager.RTC
    if (alarms.canScheduleExactAlarms()) {
        alarms.setExactAndAllowWhileIdle(type, millis, intent)
    } else {
        alarms.setAndAllowWhileIdle(type, millis, intent)
    }
}
