package app.firka.naplo.glance

class TimetableWidgetReceiver : FirkaWidgetReceiver() {
    override val glanceAppWidget = TimetableWidget()
    override val refreshAction = ACTION_MIDNIGHT

    companion object {
        // kept for MainActivity
        const val ACTION_REFRESH_WIDGET = FirkaWidgetReceiver.ACTION_REFRESH_WIDGET
        const val ACTION_MIDNIGHT = "app.firka.naplo.ACTION_TIMETABLE_WIDGET_MIDNIGHT"
    }
}
