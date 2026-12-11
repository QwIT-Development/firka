package app.firka.naplo.glance

import androidx.compose.runtime.Composable
import androidx.compose.ui.unit.dp
import androidx.glance.ColorFilter
import androidx.glance.GlanceModifier
import androidx.glance.Image
import androidx.glance.ImageProvider
import androidx.glance.appwidget.cornerRadius
import androidx.glance.background
import androidx.glance.color.ColorProvider
import androidx.glance.layout.Alignment
import androidx.glance.layout.Box
import androidx.glance.layout.Row
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxWidth
import androidx.glance.layout.padding
import androidx.glance.layout.size
import androidx.glance.layout.width
import app.firka.naplo.model.Colors
import app.firka.naplo.glance.WidgetLesson
import java.time.format.DateTimeFormatterBuilder

val hhmm = DateTimeFormatterBuilder()
    .appendPattern("H:mm")
    .toFormatter()

@Composable
fun LessonCard(
    lesson: WidgetLesson,
    colors: Colors,
    modifier: GlanceModifier = GlanceModifier,
) {
    val roomBadgeWidthDp = 48f
    val subjectColumnWidthDp = 226f
    Box(modifier =
        modifier
            .fillMaxWidth()
            .padding(4.dp, 0.dp)
            .cornerRadius(16.dp)
            .background(colors.card)
    ) {
        var bgColor = colors.a15p
        var fgColor = colors.textSecondary

        if (lesson.substituteTeacher != null) {
            bgColor = colors.warning15p
            fgColor = colors.warningText
        }


        Box(modifier = GlanceModifier.padding(12.dp)) {
            Row(modifier = GlanceModifier.fillMaxWidth()) {
                val badgePadding = GlanceModifier.padding(8.dp, 4.dp)
                val lessonNumberBadgeModifier = GlanceModifier.cornerRadius(16.dp).width(24.dp)
                val roomBadgeModifier = GlanceModifier.cornerRadius(16.dp).width(roomBadgeWidthDp.dp)

                Row(
                    modifier = GlanceModifier.width(subjectColumnWidthDp.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    if (lesson.lessonNumber != null) {
                        Box(
                            modifier = lessonNumberBadgeModifier.background(bgColor),
                            contentAlignment = Alignment.Center,
                        ) {
                            FontText(lesson.lessonNumber.toString(), WidgetFont.Body, fgColor, GlanceModifier.padding(4.dp, 4.dp))
                        }
                        Spacer(modifier = GlanceModifier.width(4.dp))
                    }
                    Image(
                        provider = ImageProvider(subjectIcon(lesson.icon)),
                        contentDescription = null,
                        colorFilter = ColorFilter.tint(ColorProvider(colors.accent, colors.accent)),
                        modifier = GlanceModifier.size(20.dp),
                    )
                    Spacer(modifier = GlanceModifier.width(6.dp))
                    // the subject column less the number badge and icon
                    FontText(lesson.name, WidgetFont.TitleSmall, colors.textPrimary, maxWidth = (subjectColumnWidthDp - 60f).dp)
                }

                Row(verticalAlignment = Alignment.CenterVertically) {
                    FontText(lesson.start.format(hhmm), WidgetFont.BodyLarge, colors.textPrimary)
                    Spacer(modifier = GlanceModifier.width(8.dp))
                    val roomName = lesson.roomName ?: "N/A"
                    Box(
                        modifier = roomBadgeModifier.background(colors.a15p),
                        contentAlignment = Alignment.Center,
                    ) {
                        FontText(roomName, WidgetFont.Body, colors.accent, GlanceModifier.padding(4.dp, 4.dp), maxWidth = (roomBadgeWidthDp - 8f).dp)
                    }
                }
            }
        }
    }
}