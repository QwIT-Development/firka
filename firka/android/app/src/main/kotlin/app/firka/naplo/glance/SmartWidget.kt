package app.firka.naplo.glance

import android.content.Context
import android.os.SystemClock
import android.util.TypedValue
import android.widget.RemoteViews
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.datastore.preferences.core.Preferences
import androidx.glance.ColorFilter
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.Image
import androidx.glance.ImageProvider
import androidx.glance.LocalSize
import androidx.glance.appwidget.AndroidRemoteViews
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.SizeMode
import androidx.glance.appwidget.cornerRadius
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
import androidx.glance.text.Text
import androidx.glance.text.TextStyle
import app.firka.naplo.R
import app.firka.naplo.model.Colors
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.time.Duration
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.LocalTime

// What the smart widget shows at a moment of the day, see the Widgets section
// of the design
private sealed interface SmartState {
    data class Greeting(val icon: Int, val title: String, val subtitle: String) : SmartState
    data class Countdown(val until: LocalDateTime) : SmartState
    data class Lesson(val lesson: WidgetLesson) : SmartState
    data class Break(val next: WidgetLesson) : SmartState
}

// Works like a clock widget: the times tick by themselves in a Chronometer,
// and an alarm wakes it only when it has to show something else.
class SmartWidget : GlanceAppWidget() {

    override val sizeMode: SizeMode
        get() = SizeMode.Exact

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        // read once up front so the first frame isn't empty
        val first = withContext(Dispatchers.IO) { WidgetData.load(context) }
        provideContent {
            val version = currentState<Preferences>()[DATA_VERSION]
            val data = if (version == null) first else WidgetData.load(context)
            // switch a second early: an alarm can land a moment late, and the
            // countdown would show -00:01 until it does
            val now = LocalDateTime.now().plus(SWITCH_LEAD)
            val change = data?.let { nextChange(it, now) }?.minus(SWITCH_LEAD)
            // in a lesson the progress bar moves every few minutes, but only
            // while the phone is awake to show it
            val tick = data?.let { stateAt(it, now) as? SmartState.Lesson }
                ?.let { now.withSecond(0).withNano(0).plus(PROGRESS_STEP) }
            val nextTick = tick?.takeIf { change == null || it.isBefore(change) }
            scheduleWidgetRefresh(
                context,
                SmartWidgetReceiver::class.java,
                SmartWidgetReceiver.ACTION_REFRESH,
                nextTick ?: change,
                wake = nextTick == null,
            )
            if (data == null) SignedOut() else Content(context, data, stateAt(data, now))
        }
    }

    private fun today(data: WidgetData, now: LocalDateTime) =
        data.lessons.filter { it.start.toLocalDate() == now.toLocalDate() }

    // the day cycle of the home greeting, see getDayCycle in extensions.dart
    private val cycleEnds = listOf(LocalTime.of(5, 30), LocalTime.of(9, 0), LocalTime.of(14, 0), LocalTime.of(18, 0))

    private fun greeting(data: WidgetData, now: LocalDateTime): String {
        val time = now.toLocalTime()
        val key = when {
            time.isBefore(cycleEnds[0]) -> "good_night"
            time.isBefore(cycleEnds[1]) -> "good_morning"
            time.isBefore(cycleEnds[2]) -> "good_day"
            time.isBefore(cycleEnds[3]) -> "good_afternoon"
            else -> "good_night"
        }
        val template = data.text(key, "{p}")
        return if (data.name.isBlank()) {
            template.replace(", {p}", "").replace(" {p}", "").replace("{p}", "")
        } else {
            template.replace("{p}", data.name)
        }
    }

    private fun stateAt(data: WidgetData, now: LocalDateTime): SmartState {
        val lessons = today(data, now)
        val first = lessons.firstOrNull()
        if (first == null || !now.isBefore(lessons.last().end)) {
            return SmartState.Greeting(R.drawable.widget_ic_moon, greeting(data, now), data.text("get_ready", ""))
        }
        if (now.isBefore(first.start)) {
            return if (Duration.between(now, first.start) <= COUNTDOWN_FROM) {
                SmartState.Countdown(first.start)
            } else {
                SmartState.Greeting(R.drawable.widget_ic_sun, greeting(data, now), data.text("starting_soon", ""))
            }
        }
        val current = lessons.firstOrNull { !now.isBefore(it.start) && now.isBefore(it.end) }
        return if (current != null) {
            SmartState.Lesson(current)
        } else {
            SmartState.Break(lessons.first { now.isBefore(it.start) })
        }
    }

    // the next moment the widget shows something else: a lesson starting or
    // ending, the countdown starting, the greeting changing, a new day
    private fun nextChange(data: WidgetData, now: LocalDateTime): LocalDateTime {
        val day = now.toLocalDate()
        val lessons = today(data, now)
        val moments = buildList {
            lessons.forEach { add(it.start); add(it.end) }
            lessons.firstOrNull()?.let { add(it.start.minus(COUNTDOWN_FROM)) }
            cycleEnds.forEach { add(day.atTime(it)) }
            add(LocalDate.now().plusDays(1).atStartOfDay())
        }
        return moments.filter { it.isAfter(now) }.min()
    }

    @Composable
    private fun SignedOut() {
        Box(
            modifier = GlanceModifier.background(Color(0xFFFAFFF0)).padding(16.dp).fillMaxSize(),
            contentAlignment = Alignment.Center,
        ) {
            Text(
                "Widget használata előtt jelentkezz be",
                style = TextStyle(color = color(Color(0xFF394C0A)), fontSize = 12.sp),
            )
        }
    }

    @Composable
    private fun Content(context: Context, data: WidgetData, state: SmartState) {
        val c = data.colors
        // one cell tall: no room for the icon on top, so the text is centered
        val compact = isCompact()
        Column(
            modifier = GlanceModifier
                .fillMaxSize()
                .cornerRadius(if (compact) 24.dp else 28.dp)
                .background(c.background)
                .padding(if (compact) 12.dp else 16.dp),
            verticalAlignment = if (compact) Alignment.CenterVertically else Alignment.Top,
        ) {
            if (!compact) Icon(
                when (state) {
                    is SmartState.Greeting -> state.icon
                    is SmartState.Countdown -> R.drawable.widget_ic_school
                    is SmartState.Lesson -> subjectIcon(state.lesson.icon)
                    is SmartState.Break -> subjectIcon(state.next.icon)
                },
                c,
            )
            if (!compact) Spacer(GlanceModifier.defaultWeight())
            when (state) {
                is SmartState.Greeting -> {
                    Small(state.title, c)
                    Spacer(GlanceModifier.height(4.dp))
                    Title(state.subtitle, c)
                }
                is SmartState.Countdown -> {
                    Title(data.text("starting_soon", ""), c)
                    Spacer(GlanceModifier.height(8.dp))
                    Ticking(context, state.until, c.textPrimary, 20f, bold = true)
                }
                is SmartState.Lesson -> {
                    val lesson = state.lesson
                    val hasTest = lesson.testTopic != null || lesson.testMethod != null
                    if (hasTest || compact) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            // leaves room for the two chips beside it
                            FontText(lesson.name, WidgetFont.TitleSmall, c.textPrimary, maxWidth = LocalSize.current.width - 150.dp)
                            Spacer(GlanceModifier.width(8.dp))
                            Chips(data, lesson)
                        }
                        if (hasTest && !compact) {
                            Spacer(GlanceModifier.height(6.dp))
                            TestRow(lesson, c)
                        }
                    } else {
                        Title(lesson.name, c)
                        Spacer(GlanceModifier.height(4.dp))
                        Chips(data, lesson)
                    }
                    Spacer(GlanceModifier.height(if (compact) 8.dp else 12.dp))
                    // stacked, not a row: the chronometer takes the whole row and pushes the end time out
                    Box(modifier = GlanceModifier.fillMaxWidth()) {
                        Ticking(
                            context,
                            lesson.end,
                            c.textSecondary,
                            12f,
                            format = data.text("time_left", "{t}").replace("{t}", "%s"),
                        )
                        Box(modifier = GlanceModifier.fillMaxWidth(), contentAlignment = Alignment.CenterEnd) {
                            Small(lesson.end.format(hhmm), c)
                        }
                    }
                    Spacer(GlanceModifier.height(4.dp))
                    Progress(lesson, c)
                }
                is SmartState.Break -> {
                    FontText(
                        "${state.next.start.format(hhmm)} • ${data.text("next_lesson", "")}",
                        WidgetFont.BodyLarge,
                        c.textSecondary,
                    )
                    Spacer(GlanceModifier.height(8.dp))
                    Title(state.next.name, c)
                    Spacer(GlanceModifier.height(4.dp))
                    Chips(data, state.next)
                }
            }
        }
    }

    // a countdown the launcher ticks by itself, the app isn't involved
    @Composable
    private fun Ticking(
        context: Context,
        until: LocalDateTime,
        textColor: Color,
        sizeSp: Float,
        bold: Boolean = false,
        format: String? = null,
    ) {
        val left = Duration.between(LocalDateTime.now(), until).toMillis().coerceAtLeast(0)
        val layout = if (bold) R.layout.widget_chronometer_bold else R.layout.widget_chronometer
        val views = RemoteViews(context.packageName, layout).apply {
            setChronometer(R.id.widget_chronometer, SystemClock.elapsedRealtime() + left, format, true)
            setChronometerCountDown(R.id.widget_chronometer, true)
            setTextColor(R.id.widget_chronometer, textColor.toArgb())
            setTextViewTextSize(R.id.widget_chronometer, TypedValue.COMPLEX_UNIT_SP, sizeSp)
        }
        AndroidRemoteViews(views)
    }

    // the design's 8dp bar, filled up to how much of the lesson has passed
    @Composable
    private fun Progress(lesson: WidgetLesson, c: Colors) {
        val total = Duration.between(lesson.start, lesson.end).seconds.coerceAtLeast(1)
        val done = Duration.between(lesson.start, LocalDateTime.now()).seconds.coerceIn(0, total)
        val width = (LocalSize.current.width.value - if (isCompact()) 24f else 32f).coerceAtLeast(0f)
        Box(modifier = GlanceModifier.fillMaxWidth().height(8.dp).cornerRadius(4.dp).background(c.a15p)) {
            Box(modifier = GlanceModifier.width((width * done / total).dp).height(8.dp).cornerRadius(4.dp).background(c.accent)) {}
        }
    }

    @Composable
    private fun isCompact() = LocalSize.current.height < 130.dp

    @Composable
    private fun TestRow(lesson: WidgetLesson, c: Colors) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Image(
                provider = ImageProvider(R.drawable.widget_ic_test),
                contentDescription = null,
                colorFilter = ColorFilter.tint(color(c.accent)),
                modifier = GlanceModifier.size(16.dp),
            )
            Spacer(GlanceModifier.width(8.dp))
            lesson.testTopic?.let {
                FontText(it, WidgetFont.BodyLarge, c.textPrimary)
                Spacer(GlanceModifier.width(8.dp))
            }
            lesson.testMethod?.let { FontText(it, WidgetFont.Body, c.textSecondary) }
        }
    }

    @Composable
    private fun Icon(res: Int, c: Colors) {
        Image(
            provider = ImageProvider(res),
            contentDescription = null,
            colorFilter = ColorFilter.tint(color(c.accent)),
            modifier = GlanceModifier.size(24.dp),
        )
    }

    @Composable
    private fun Title(text: String, c: Colors) {
        FontText(text, WidgetFont.Title, c.textPrimary)
    }

    @Composable
    private fun Small(text: String, c: Colors) {
        FontText(text, WidgetFont.Body, c.textSecondary)
    }

    @Composable
    private fun Chips(data: WidgetData, lesson: WidgetLesson) {
        Row {
            lesson.lessonNumber?.let {
                Chip(data.text("lesson_number", "{n}.").replace("{n}", it.toString()), data.colors)
                Spacer(GlanceModifier.width(4.dp))
            }
            lesson.roomName?.let { Chip(it, data.colors) }
        }
    }

    @Composable
    private fun Chip(text: String, c: Colors) {
        Box(modifier = GlanceModifier.height(18.dp).cornerRadius(10.dp).background(c.a15p).padding(6.dp, 0.dp), contentAlignment = Alignment.Center) {
            FontText(text, WidgetFont.Body, c.accent)
        }
    }

    private fun color(c: Color) = ColorProvider(c, c)

    companion object {
        private val COUNTDOWN_FROM: Duration = Duration.ofHours(1)
        private val SWITCH_LEAD: Duration = Duration.ofSeconds(1)
        val PROGRESS_STEP: Duration = Duration.ofMinutes(5)
    }
}
