import 'package:kreta_student/consts.dart';
import 'package:firka_student_common/core/lesson_sync.dart';
import 'package:firka_common/core/extensions.dart';
import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/core/settings/settings_schema.dart';
import 'package:firka_common/ui/components/firka_card.dart';
import 'package:firka/app/app_state.dart';
import 'package:firka_common/ui/theme/style.dart';
import 'package:kreta_student/data/models/lesson_cache_model.dart';
import 'package:kreta_student/data/util.dart';
import 'package:firka_common/ui/components/filled_circle.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:majesticons_flutter/majesticons_flutter.dart';

import 'package:firka/ui/components/common_bottom_sheets.dart';
import 'package:firka_student_common/ui/shared/class_icon.dart';
import 'package:firka_common/ui/shared/firka_icon.dart';
import 'bubble_test.dart';
import 'package:firka_student_common/core/subject_overrides.dart';

class LessonWidget extends StatelessWidget {
  final AppInitialization data;
  final LessonCacheModel lesson;
  final bool active;

  /// One 40px row: number, icon, name, start and room
  final bool compact;

  /// Renders from this style instead of the global one, so a preview can
  /// show a theme the user has not applied.
  final FirkaStyle? style;

  const LessonWidget(
    this.data,
    this.lesson, {
    this.active = false,
    this.compact = false,
    this.style,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final style = this.style ?? appStyle;
    // we dont like events
    assert(lesson.type != TimetableConsts.event);
    final showTests = Settings.ttToastTestsAndHw.value;

    final test = lesson.test.loadAndGet();

    final isSubstituted = lesson.substituteTeacher != null;
    final showSubstitutions =
        isSubstituted && Settings.ttToastSubstitution.value;
    final showLessonNos = Settings.ttToastLessonNo.value;
    final isDismissed = lesson.type == "UresOra" || lesson.isExcused;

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

    if (compact) {
      return _compactRow(
        context,
        style,
        subjectName: lesson.subject.loadAndGet()!.displayName.firstUpper(),
        accent: accent,
        secondary: secondary,
        bgColor: bgColor,
        isDismissed: isDismissed,
        showLessonNos: showLessonNos,
      );
    }

    List<Widget> elements = [];

    var subjectName = lesson.subject.loadAndGet()!.displayName.firstUpper();

    var roomName = lesson.roomName;

    elements.add(
      GestureDetector(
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
          height: 64,
          borderColor: active ? style.colors.accent : null,
          margin: EdgeInsets.all(0),
          padding: EdgeInsets.only(left: 14, right: 16),
          color: isDismissed ? style.colors.cardTranslucent : style.colors.card,
          attached: showTests && test != null ? Attach.bottom : Attach.none,
          shadow: !isDismissed,
          child: Column(
            spacing: 12,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  !showLessonNos
                      ? SizedBox()
                      : SizedBox(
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
                                style: style.fonts.B_14SB.apply(
                                  color: secondary,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                  FilledCircle(
                    diameter: 36,
                    color: bgColor,
                    child: ClassIconWidget(
                      subject: lesson.subject.loadAndGet()!,
                      color: accent,
                      size: 24,
                    ),
                  ),
                  SizedOverflowBox(
                    size: Size(12, 0),
                    child: !showTests && test != null
                        ? Transform.translate(
                            offset: Offset(4, -20),
                            child: BubbleTest(style: style),
                          )
                        : SizedBox(),
                  ),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      spacing: 12,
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
                              showSubstitutions
                                  ? Text(
                                      lesson.substituteTeacher!.shortenName(),
                                      style: style.fonts.B_14R.apply(
                                        color: style.colors.textSecondary,
                                      ),
                                    )
                                  : SizedBox(),
                            ],
                          ),
                        ),
                        isDismissed
                            ? Text(
                                lesson.isExcused
                                    ? data.l10n.lesson_excused
                                    : data.l10n.class_dismissed,
                                style: style.fonts.B_14R.apply(
                                  color: style.colors.textSecondary,
                                ),
                              )
                            : Flexible(
                                fit: FlexFit.loose,
                                child: Card(
                                  shadowColor: Colors.transparent,
                                  color: style.colors.a15p,
                                  margin: EdgeInsets.all(0),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 6,
                                    ),
                                    child: Text(
                                      roomName!,
                                      style: style.fonts.B_14R.apply(
                                        color: style.colors.secondary,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                              ),
                      ],
                    ),
                  ),
                  if (!isDismissed) SizedBox(width: 8),
                  if (!isDismissed)
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          lesson.start.toLocal().format(
                            data.l10n,
                            FormatMode.hmm,
                          ),
                          style: style.fonts.B_14R.apply(
                            color: style.colors.textPrimary,
                          ),
                        ),
                        Text(
                          lesson.end.toLocal().format(
                            data.l10n,
                            FormatMode.hmm,
                          ),
                          style: style.fonts.B_14R.apply(
                            color: style.colors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (test != null && showTests) {
      var topic = test.topic?.firstUpper() ?? "";
      var method = test.method.firstUpper();

      elements.add(
        GestureDetector(
          onTap: () {
            showTestBottomSheet(context, data, test);
          },
          child: FirkaCard.single(
            style: style,
            height: 48,
            padding: EdgeInsets.symmetric(horizontal: 16),
            margin: EdgeInsets.only(top: 4),
            attached: Attach.top,
            child: Row(
              children: [
                FirkaIconWidget(
                  FirkaIconType.majesticons,
                  Majesticon.editPen4Solid,
                  color: style.colors.accent,
                  size: 20,
                ),
                SizedBox(width: 8),
                LimitedBox(
                  maxWidth: 160,
                  child: Text(
                    topic,
                    style: style.fonts.B_16SB.apply(
                      color: style.colors.textPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                SizedBox(width: 12),
                Flexible(
                  fit: FlexFit.loose,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      method,
                      style: style.fonts.B_14R.apply(
                        color: style.colors.textSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: elements,
    );
  }

  Widget _compactRow(
    BuildContext context,
    FirkaStyle style, {
    required String subjectName,
    required Color accent,
    required Color secondary,
    required Color bgColor,
    required bool isDismissed,
    required bool showLessonNos,
  }) {
    final room = lesson.roomName ?? "";
    final small = style.fonts.B_14R;
    return GestureDetector(
      onTap: () => showLessonBottomSheet(
        context,
        data,
        lesson,
        accent,
        secondary,
        bgColor,
      ),
      child: FirkaCard.single(
        style: style,
        height: 40,
        borderColor: active ? style.colors.accent : null,
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        color: isDismissed ? style.colors.cardTranslucent : style.colors.card,
        shadow: !isDismissed,
        child: Row(
          spacing: 8,
          children: [
            if (showLessonNos)
              Text(
                lesson.dailyNth.toString(),
                style: style.fonts.B_14SB.apply(color: accent),
              ),
            ClassIconWidget(
              subject: lesson.subject.loadAndGet()!,
              color: accent,
              size: 20,
            ),
            Expanded(
              child: Text(
                subjectName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: style.fonts.B_16SB.apply(
                  color: isDismissed
                      ? style.colors.textSecondary
                      : style.colors.textPrimary,
                ),
              ),
            ),
            if (isDismissed)
              Text(
                lesson.isExcused
                    ? data.l10n.lesson_excused
                    : data.l10n.tt_lesson_cancelled,
                style: small.apply(color: style.colors.textSecondary),
              )
            else ...[
              Text(
                lesson.start.format(data.l10n, FormatMode.hmm),
                style: small.apply(color: style.colors.textSecondary),
              ),
              if (room.isNotEmpty)
                Container(
                  height: 18,
                  constraints: const BoxConstraints(maxWidth: 90),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: style.colors.a15p,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    room,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: small.apply(color: style.colors.secondary),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
