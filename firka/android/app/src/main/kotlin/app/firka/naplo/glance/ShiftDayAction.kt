package app.firka.naplo.glance

import android.content.Context
import androidx.datastore.preferences.core.intPreferencesKey
import androidx.datastore.preferences.core.longPreferencesKey
import androidx.glance.GlanceId
import androidx.glance.action.ActionParameters
import androidx.glance.appwidget.action.ActionCallback
import androidx.glance.appwidget.state.updateAppWidgetState
import java.time.LocalDate

// How many school days the timetable widget is moved from today, and the day
// that was picked on, so the next day starts on today again
val DAY_OFFSET = intPreferencesKey("day_offset")
val PICKED_ON = longPreferencesKey("picked_on")
val SHIFT_BY = ActionParameters.Key<Int>("shift_by")

class ShiftDayAction : ActionCallback {
    override suspend fun onAction(context: Context, glanceId: GlanceId, parameters: ActionParameters) {
        val by = parameters[SHIFT_BY] ?: return
        val today = LocalDate.now().toEpochDay()
        updateAppWidgetState(context, glanceId) { prefs ->
            val offset = if (prefs[PICKED_ON] == today) prefs[DAY_OFFSET] ?: 0 else 0
            prefs[DAY_OFFSET] = offset + by
            prefs[PICKED_ON] = today
            prefs[DATA_VERSION] = System.currentTimeMillis()
        }
        TimetableWidget().update(context, glanceId)
    }
}
