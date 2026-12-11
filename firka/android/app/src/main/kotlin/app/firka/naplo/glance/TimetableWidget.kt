package app.firka.naplo.glance

import android.content.Context
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.datastore.preferences.core.Preferences
import androidx.glance.ColorFilter
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.Image
import androidx.glance.ImageProvider
import androidx.glance.LocalSize
import androidx.glance.action.actionParametersOf
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.SizeMode
import androidx.glance.appwidget.action.actionRunCallback
import androidx.glance.appwidget.cornerRadius
import androidx.glance.appwidget.lazy.LazyColumn
import androidx.glance.appwidget.lazy.items
import androidx.glance.appwidget.provideContent
import androidx.glance.background
import androidx.glance.color.ColorProvider
import androidx.glance.currentState
import androidx.glance.layout.Alignment
import androidx.glance.layout.Box
import androidx.glance.layout.Column
import androidx.glance.layout.Row
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.fillMaxWidth
import androidx.glance.layout.height
import androidx.glance.layout.padding
import androidx.glance.layout.size
import androidx.glance.layout.width
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextStyle
import app.firka.naplo.R
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.time.LocalDate
import java.time.format.DateTimeFormatter
import java.util.Locale

class TimetableWidget : GlanceAppWidget() {

    override val sizeMode: SizeMode
        get() = SizeMode.Exact

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        // read once up front so the first frame isn't empty
        val first = withContext(Dispatchers.IO) { WidgetData.load(context) }
        provideContent {
            val state = currentState<Preferences>()
            val data = if (state[DATA_VERSION] == null) first else WidgetData.load(context)
            // "today" moves at midnight
            scheduleWidgetRefresh(
                context,
                TimetableWidgetReceiver::class.java,
                TimetableWidgetReceiver.ACTION_MIDNIGHT,
                data?.let { LocalDate.now().plusDays(1).atStartOfDay() },
            )
            if (data == null) SignedOut() else Content(data, state)
        }
    }

    @Composable
    private fun Content(data: WidgetData, state: Preferences) {
        val c = data.colors
        val today = LocalDate.now()
        val days = data.lessons.map { it.start.toLocalDate() }.distinct()
        // the first school day from today (or the day the app asked for) on
        val base = data.displayDate ?: today
        val baseIndex = days.indexOfFirst { !it.isBefore(base) }.let { if (it < 0) days.lastIndex else it }
        val offset = if (state[PICKED_ON] == today.toEpochDay()) state[DAY_OFFSET] ?: 0 else 0
        val index = (baseIndex + offset).coerceIn(0, (days.size - 1).coerceAtLeast(0))
        val day = days.getOrNull(index)
        val lessons = data.lessons.filter { it.start.toLocalDate() == day }

        Column(
            modifier = GlanceModifier
                .fillMaxSize()
                .cornerRadius(24.dp)
                .background(c.background)
                .padding(12.dp),
        ) {
            Row(
                modifier = GlanceModifier.fillMaxWidth().padding(4.dp, 0.dp, 4.dp, 8.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Box(modifier = GlanceModifier.defaultWeight()) {
                    FontText(dayLabel(data, day, today), WidgetFont.Body, c.textSecondary, maxWidth = LocalSize.current.width - 100.dp)
                }
                Arrow(R.drawable.widget_ic_chevron_left, -1, enabled = index > 0, data)
                Spacer(GlanceModifier.width(4.dp))
                Arrow(R.drawable.widget_ic_chevron_right, 1, enabled = index < days.size - 1, data)
            }
            if (lessons.isEmpty()) {
                FontText(data.text("no_lessons", ""), WidgetFont.BodyLarge, c.textSecondary, GlanceModifier.padding(4.dp))
            } else {
                LazyColumn {
                    items(lessons, itemId = { it.start.toEpochSecond(java.time.ZoneOffset.UTC) }) { lesson ->
                        Column {
                            LessonCard(lesson, data.colors)
                            Spacer(GlanceModifier.height(4.dp))
                        }
                    }
                }
            }
        }
    }

    private fun dayLabel(data: WidgetData, day: LocalDate?, today: LocalDate): String {
        if (day == null) return ""
        if (day == today) return data.text("timetable_today", "")
        val pattern = if (data.language == "hu") "MMMM d., EEEE" else "EEEE, MMMM d"
        return day.format(DateTimeFormatter.ofPattern(pattern, Locale.forLanguageTag(data.language)))
            .replaceFirstChar { it.uppercase() }
    }

    @Composable
    private fun Arrow(icon: Int, by: Int, enabled: Boolean, data: WidgetData) {
        val c = data.colors
        val tint = if (enabled) c.accent else c.a15p
        var modifier = GlanceModifier.size(28.dp).cornerRadius(14.dp).background(c.card)
        if (enabled) modifier = modifier.clickable(actionRunCallback<ShiftDayAction>(actionParametersOf(SHIFT_BY to by)))
        Box(modifier = modifier, contentAlignment = Alignment.Center) {
            Image(
                provider = ImageProvider(icon),
                contentDescription = null,
                colorFilter = ColorFilter.tint(ColorProvider(tint, tint)),
                modifier = GlanceModifier.size(18.dp),
            )
        }
    }

    @Composable
    private fun SignedOut() {
        Box(
            modifier = GlanceModifier.background(Color(0xFFFAFFF0)).padding(16.dp).fillMaxSize(),
            contentAlignment = Alignment.Center,
        ) {
            Text(
                "Widget használata előtt jelentkezz be",
                style = TextStyle(color = ColorProvider(Color(0xFF394C0A), Color(0xFF394C0A)), fontSize = 12.sp, fontWeight = FontWeight.Medium),
            )
        }
    }
}
