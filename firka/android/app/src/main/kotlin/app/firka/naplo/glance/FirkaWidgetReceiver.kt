package app.firka.naplo.glance

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.util.Log
import androidx.glance.appwidget.GlanceAppWidgetReceiver
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch

// Redraws its widgets when the app writes new data or their alarm fires. The
// work runs off the main thread, which the app may hold for seconds during a
// sync.
abstract class FirkaWidgetReceiver : GlanceAppWidgetReceiver() {

    // the alarm this kind of widget keeps for its next change
    abstract val refreshAction: String

    override fun onDisabled(context: Context) {
        super.onDisabled(context)
        // the last one of these is gone, so is its alarm
        scheduleWidgetRefresh(context, javaClass, refreshAction, null)
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action !in REFRESH_ACTIONS) return
        // APPWIDGET_UPDATE already holds the broadcast open in the parent
        val pending: PendingResult? = goAsync()
        CoroutineScope(SupervisorJob() + Dispatchers.Default).launch {
            try {
                refreshAll(context, glanceAppWidget)
            } catch (e: Exception) {
                Log.e("FirkaWidget", "refresh failed", e)
            } finally {
                pending?.finish()
            }
        }
    }

    companion object {
        const val ACTION_REFRESH_WIDGET = "app.firka.naplo.ACTION_REFRESH_WIDGET"

        private val REFRESH_ACTIONS = setOf(
            ACTION_REFRESH_WIDGET,
            SmartWidgetReceiver.ACTION_REFRESH,
            TimetableWidgetReceiver.ACTION_MIDNIGHT,
            AppWidgetManager.ACTION_APPWIDGET_UPDATE,
        )
    }
}
