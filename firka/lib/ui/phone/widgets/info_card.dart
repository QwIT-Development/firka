import 'package:firka/core/demo_mode.dart';
import 'package:firka/app/app_state.dart';
import 'package:firka/core/extensions.dart';
import 'package:firka_common/core/grade_helper.dart';
import 'package:firka_common/data/models/grade_cache_model.dart';
import 'package:firka_common/data/models/homework_cache_model.dart';
import 'package:firka_common/data/models/message_cache_model.dart';
import 'package:firka_common/data/models/omission_cache_model.dart';
import 'package:firka_common/data/models/subject_cache_model.dart';
import 'package:firka_common/data/models/test_cache_model.dart';
import 'package:firka/ui/components/common_bottom_sheets.dart';
import 'package:firka_common/ui/components/firka_card.dart';
import 'package:firka_common/ui/components/grade.dart';
import 'package:firka/ui/shared/class_icon.dart';
import 'package:firka/ui/shared/firka_icon.dart';
import 'package:firka/ui/theme/style.dart';
import 'package:firka_common/data/util.dart';
import 'package:firka_common/ui/components/filled_circle.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:kreta_api/kreta_api.dart';
import 'package:majesticons_flutter/majesticons_flutter.dart';
import 'package:firka_common/core/subject_overrides.dart';

class InfoCard extends StatelessWidget {
  final void Function(BuildContext)? onTap;
  final Widget icon;
  final List<String> texts;
  final List<Widget> right;

  /// Renders from this style instead of the global one, so a preview can show
  /// a theme the user has not applied.
  final FirkaStyle? style;

  // A getter, not a field: a field initializer cannot read `style`
  List<TextStyle> get textSyles {
    final style = this.style ?? appStyle;
    return [
      style.fonts.B_16SB.apply(color: style.colors.textPrimary),
      style.fonts.B_14R.apply(color: style.colors.textSecondary),
    ];
  }

  const InfoCard({
    required this.icon,
    required this.texts,
    this.right = const [],
    this.onTap,
    this.style,
    super.key,
  });

  static Widget buildSubject(Color color, SubjectCacheModel subject) {
    return FilledCircle(
      diameter: 32,
      color: color.withAlpha(38),
      child: ClassIconWidget(subject: subject, color: color, size: 20),
    );
  }

  factory InfoCard.test(TestCacheModel test, {FirkaStyle? style}) {
    final s = style ?? appStyle;
    final color = s.colors.accent;

    final subject = test.lesson.loadAndGet()!.subject.loadAndGet()!;

    return InfoCard(
      style: style,
      icon: FilledCircle(
        diameter: 36,
        color: color.withAlpha(38),
        child: FirkaIconWidget(
          FirkaIconType.majesticons,
          Majesticon.editPen4Solid,
          color: color,
          size: 24,
        ),
      ),
      texts: [
        (shownTopic(test.topic) ?? test.method).firstUpper(),
        subject.displayName.firstUpper(),
      ],
      right: [buildSubject(color, subject)],
      onTap: (context) => showTestBottomSheet(context, initData, test),
    );
  }

  factory InfoCard.testDesc(TestCacheModel test, {FirkaStyle? style}) {
    final s = style ?? appStyle;
    if (test.topic == null) {
      return InfoCard.test(test, style: style);
    }

    final subject = test.lesson.loadAndGet()!.subject.loadAndGet()!;

    final color = s.colors.accent;

    return InfoCard(
      style: style,
      icon: FilledCircle(
        diameter: 36,
        color: color.withAlpha(38),
        child: FirkaIconWidget(
          FirkaIconType.majesticons,
          Majesticon.editPen4Solid,
          color: color,
          size: 24,
        ),
      ),
      texts: [shownText(test.topic!.firstUpper()), test.method.firstUpper()],
      right: [buildSubject(color, subject)],
      onTap: (context) => showTestBottomSheet(context, initData, test),
    );
  }

  factory InfoCard.messageItem(MessageCacheModel item, {FirkaStyle? style}) {
    final s = style ?? appStyle;
    return InfoCard(
      style: style,
      icon: FilledCircle(
        diameter: 36,
        color: s.colors.accent,
        child: Text(
          shownName(item.author)[0],
          style: s.fonts.H_H2.apply(color: s.colors.textPrimary),
        ),
      ),
      texts: [shownText(item.title), shownName(item.author)],
      onTap: (context) => showMessageBottomSheet(context, initData, item),
    );
  }

  factory InfoCard.omission(
    List<OmissionCacheModel> omissions, {
    FirkaStyle? style,
  }) {
    final s = style ?? appStyle;
    String title = "-";
    Color color = s.colors.accent;
    FirkaIconType iconType = FirkaIconType.majesticons;
    Object iconData = "check";
    for (final state in [
      (
        OmissionState.pending,
        s.colors.warningAccent,
        FirkaIconType.majesticons,
        Majesticon.timerSolid,
      ),
      (
        OmissionState.unexcused,
        s.colors.errorAccent,
        FirkaIconType.majesticons,
        Majesticon.restrictedLine,
      ),
      (
        OmissionState.excused,
        s.colors.accent,
        FirkaIconType.majesticonsLocal,
        "check",
      ),
    ]) {
      final count = omissions.where((o) => o.state == state.$1).length;

      if (count == 0) {
        continue;
      }

      title = initData.l10n.omissions_count(state.$1.name, count);
      color = state.$2;
      iconType = state.$3;
      iconData = state.$4;
      break;
    }
    return InfoCard(
      style: style,
      icon: FilledCircle(
        diameter: 36,
        color: color.withAlpha(38),
        child: FirkaIconWidget(iconType, iconData, color: color, size: 24),
      ),
      texts: [
        title,
        DateFormat.MMMMd(
          initData.l10n.localeName,
        ).format(omissions.first.createdAt).firstUpper(),
      ],
      onTap: (context) =>
          showOmissionBottomSheet(context, initData, title, omissions),
    );
  }

  factory InfoCard.homework(HomeworkCacheModel homework, {FirkaStyle? style}) {
    final s = style ?? appStyle;
    final subject = homework.subject.loadAndGet()!;
    return InfoCard(
      style: style,
      icon: FilledCircle(
        diameter: 36,
        color: s.colors.accent.withAlpha(38),
        child: homework.isDone
            ? FirkaIconWidget(
                FirkaIconType.majesticonsLocal,
                "homeWithMark",
                color: s.colors.accent,
                size: 24,
              )
            : FirkaIconWidget(
                FirkaIconType.majesticons,
                Majesticon.homeSolid,
                color: s.colors.accent,
                size: 24,
              ),
      ),
      texts: [initData.l10n.homework, subject.displayName],
      right: [buildSubject(s.colors.accent, subject)],
      onTap: (context) => showHomeworkBottomSheet(context, initData, homework),
    );
  }

  factory InfoCard.gradeSubj(
    GradeCacheModel grade, {
    FirkaStyle? style,
    void Function(BuildContext)? onTap,
  }) {
    final s = style ?? appStyle;
    String? value = grade.shownValue == null ? grade.shownText : null;
    return InfoCard(
      style: style,
      icon: GradeWidget(grade, style: style),
      texts: [
        value ??
            (shownTopic(grade.topic) ?? grade.mode ?? grade.type).firstUpper(),
        grade.subject.loadAndGet()!.displayName.firstUpper(),
      ],
      right: [
        buildSubject(
          grade.shownValue != null
              ? getGradeColor(grade.shownValue!, style: style)
              : s.colors.accent,
          grade.subject.loadAndGet()!,
        ),
      ],
      onTap:
          onTap ?? (context) => showGradeBottomSheet(context, initData, grade),
    );
  }

  factory InfoCard.gradeGhost(
    int gradeValue,
    int gradeWeigth, {
    FirkaStyle? style,
    void Function(BuildContext)? onTap,
  }) {
    return InfoCard(
      style: style,
      icon: GradeWidget.gradeValue(
        style: style,
        gradeValue,
        gradeWeight: gradeWeigth,
      ),
      texts: ["${initData.l10n.ghost_grade} ($gradeWeigth%)"],
      right: [],
      onTap: onTap,
    );
  }

  factory InfoCard.gradeDesc(
    GradeCacheModel grade, {
    FirkaStyle? style,
    void Function(BuildContext)? onTap,
  }) {
    final s = style ?? appStyle;
    List<String> texts = [(grade.mode ?? grade.type).firstUpper()];

    if (grade.topic != null) {
      texts = [shownText(grade.topic!.firstUpper()), ...texts];
    }

    return InfoCard(
      style: style,
      icon: GradeWidget(grade, style: style),
      texts: texts,
      right: [buildSubject(s.colors.accent, grade.subject.loadAndGet()!)],
      onTap:
          onTap ?? (context) => showGradeBottomSheet(context, initData, grade),
    );
  }

  @override
  Widget build(BuildContext context) {
    List<Text> children = [];
    int i = 0;
    for (var text in texts) {
      children.add(
        Text(text, style: textSyles[i], overflow: TextOverflow.ellipsis),
      );
      if (i < textSyles.length) {
        i++;
      }
    }
    return GestureDetector(
      child: FirkaCard.single(
        style: style,
        height: 68,
        padding: EdgeInsets.symmetric(horizontal: 16),
        margin: EdgeInsets.all(0),
        child: Row(
          spacing: 12,
          children: [
            icon,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                spacing: 2,
                children: children,
              ),
            ),
            ...right,
          ],
        ),
      ),
      onTap: () {
        if (onTap == null) return;
        onTap!.call(context);
      },
    );
  }
}
