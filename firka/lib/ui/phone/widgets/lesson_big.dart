import 'package:firka/core/demo_mode.dart';
import 'package:firka/core/extensions.dart';
import 'package:firka_common/core/consts.dart';
import 'package:firka_common/ui/components/firka_card.dart';
import 'package:firka/app/app_state.dart';
import 'package:firka/ui/theme/style.dart';
import 'package:firka_common/data/models/lesson_cache_model.dart';
import 'package:firka_common/data/util.dart';
import 'package:firka_common/ui/components/filled_circle.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

import 'package:firka/core/debug_helper.dart';
import 'package:firka/ui/components/common_bottom_sheets.dart';
import 'package:firka/ui/shared/class_icon.dart';
import 'package:firka_common/core/subject_overrides.dart';
import 'package:firka_common/ui/shared/counter_digit.dart';

class LessonBigWidget extends StatelessWidget {
  final AppInitialization data;
  final LessonCacheModel lesson;
  final bool active;

  /// The day's last lesson, its end is when the student is free
  final bool last;

  /// A lesson of tomorrow with a test, shown in the evening
  final bool tomorrow;

  /// Renders from this style instead of the global one, so a preview can
  /// show a theme the user has not applied.
  final FirkaStyle? style;

  const LessonBigWidget(
    this.data,
    this.lesson, {
    this.active = false,
    this.last = false,
    this.tomorrow = false,
    this.style,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final style = this.style ?? appStyle;
    // we dont like events
    assert(lesson.type != TimetableConsts.event);
    final isSubstituted = lesson.substituteTeacher != null;
    final isDismissed = lesson.type == "UresOra" || lesson.isExcused;
    final test = lesson.test.loadAndGet();

    var accent = style.colors.accent;
    var secondary = style.colors.secondary;
    var bgColor = style.colors.a15p;

    if (isSubstituted) {
      accent = style.colors.warningAccent;
      secondary = style.colors.warningText;
      bgColor = style.colors.warning15p;
    }
    if (isDismissed) {
      accent = style.colors.errorAccent;
      secondary = style.colors.errorText;
      bgColor = style.colors.error15p;
    }

    var subjectName = lesson.subject.loadAndGet()!.displayName.firstUpper();

    var roomName = lesson.roomName;

    final now = timeNow();
    final left = lesson.end.difference(now);
    // The last minutes of the day count down to being free
    final countdown =
        active && last && !left.isNegative && left < const Duration(minutes: 5);

    final small = style.fonts.B_12R;
    final Widget extra;
    final started = !now.isBefore(lesson.start);
    // The test shows until the lesson starts, then its progress takes over
    if (test != null && !started) {
      extra = _testRow(style, shownText(test.topic ?? ""), test.method);
    } else if (countdown) {
      extra = _countdown(style, left);
    } else {
      extra = Column(
        spacing: 4,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                // Not started yet: how long it will be, over an empty bar
                (started
                        ? left.timeLeft(initData.l10n)
                        : lesson.end
                              .difference(lesson.start)
                              .timeLeft(initData.l10n)) ??
                    "",
                style: small.apply(color: style.colors.textSecondary),
              ),
              Text(
                lesson.end.format(initData.l10n, FormatMode.hmm),
                style: small.apply(color: style.colors.textSecondary),
              ),
            ],
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            // the value changes once a second, the bar slides between them
            child: TweenAnimationBuilder<double>(
              tween: Tween(
                end:
                    (now.difference(lesson.start).inMilliseconds /
                            lesson.end.difference(lesson.start).inMilliseconds)
                        .clamp(0.0, 1.0),
              ),
              duration: const Duration(seconds: 1),
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                backgroundColor: style.colors.a15p,
                color: style.colors.accent,
                minHeight: 8,
              ),
            ),
          ),
        ],
      );
    }

    return GestureDetector(
      onTap: () {
        showLessonBottomSheet(
          context,
          data,
          lesson,
          accent,
          secondary,
          bgColor,
        );
      },
      child: FirkaCard.single(
        style: style,
        height: 104,
        borderColor: active ? style.colors.accent : null,
        margin: EdgeInsets.only(bottom: active ? 0 : 1),
        padding: EdgeInsets.only(left: 16, right: 16),
        color: isDismissed ? style.colors.cardTranslucent : style.colors.card,
        shadow: !isDismissed,
        child: Column(
          spacing: 12,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SvgPicture.asset(
                        "assets/icons/subtract.svg",
                        color: bgColor,
                        width: 18,
                        height: 18,
                      ),
                      Text(
                        lesson.dailyNth.toString(),
                        style: small.apply(color: secondary),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                FilledCircle(
                  diameter: 32,
                  color: bgColor,
                  child: ClassIconWidget(
                    subject: lesson.subject.loadAndGet()!,
                    color: accent,
                    size: 20,
                  ),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    spacing: 8,
                    children: [
                      LimitedBox(
                        maxWidth: 155,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              subjectName,
                              style: style.fonts.B_16SB.apply(
                                color: !isDismissed
                                    ? style.colors.textPrimary
                                    : style.colors.textSecondary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (isSubstituted)
                              Text(
                                lesson.substituteTeacher!.shortenName(),
                                style: style.fonts.B_14R.apply(
                                  color: style.colors.textSecondary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
                        ),
                      ),
                      if (tomorrow)
                        Text(
                          data.l10n.tomorrow,
                          style: style.fonts.B_14R.apply(
                            color: style.colors.textSecondary,
                          ),
                        )
                      else
                        Flexible(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 8,
                            children: [
                              if (!countdown)
                                Text(
                                  lesson.start.toLocal().format(
                                    data.l10n,
                                    FormatMode.hmm,
                                  ),
                                  style: small.apply(
                                    color: style.colors.textPrimary,
                                  ),
                                ),
                              if ((roomName ?? "").isNotEmpty)
                                SizedBox(
                                  child: Container(
                                    height: 18,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                    ),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: style.colors.a15p,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      roomName!,
                                      style: small.apply(
                                        color: style.colors.secondary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            extra,
          ],
        ),
      ),
    );
  }

  /// The test's topic on the dark strip, with what kind of test it is.
  Widget _testRow(FirkaStyle style, String topic, String method) {
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: style.colors.background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        spacing: 10,
        children: [
          Expanded(
            child: Row(
              spacing: 8,
              children: [
                ClassIconWidget(
                  subject: lesson.subject.loadAndGet()!,
                  color: style.colors.accent,
                  size: 12,
                ),
                Flexible(
                  child: Text(
                    topic,
                    style: style.fonts.B_14SB.apply(
                      color: style.colors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          Text(
            method,
            style: style.fonts.B_12R.apply(color: style.colors.textSecondary),
            maxLines: 1,
          ),
        ],
      ),
    );
  }

  /// "02 perc 26 másodperc és szabad vagy", the minutes only while there
  /// are any.
  Widget _countdown(FirkaStyle style, Duration left) {
    final l10n = data.l10n;
    final min = left.inMinutes;
    final sec = left.inSeconds % 60;
    Widget digits(int value) => Row(
      spacing: 4,
      children: [
        CounterDigitWidget((value ~/ 10).toString(), style: style),
        CounterDigitWidget((value % 10).toString(), style: style),
      ],
    );
    final label = style.fonts.B_16R.apply(color: style.colors.textSecondary);
    return Row(
      spacing: 8,
      children: [
        if (min > 0) ...[
          digits(min),
          Text(l10n.starting_min_plural, style: label),
        ],
        digits(sec),
        Flexible(
          child: Text(
            "${l10n.starting_sec_plural} ${l10n.lesson_free_after}",
            style: label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
