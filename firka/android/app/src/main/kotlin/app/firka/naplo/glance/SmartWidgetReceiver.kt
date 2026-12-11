package app.firka.naplo.glance

class SmartWidgetReceiver : FirkaWidgetReceiver() {
    override val glanceAppWidget = SmartWidget()
    override val refreshAction = ACTION_REFRESH

    companion object {
        const val ACTION_REFRESH = "app.firka.naplo.ACTION_REFRESH_SMART_WIDGET"
    }
}
