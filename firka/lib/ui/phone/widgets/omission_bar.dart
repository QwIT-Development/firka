import 'package:firka/app/app_state.dart';
import 'package:firka_common/core/extensions.dart';
import 'package:firka_common/core/debug_helper.dart';
import 'package:kreta_student/data/models/lesson_cache_model.dart';
import 'package:firka_common/ui/components/firka_card.dart';
import 'package:kreta_student/data/models/omission_cache_model.dart';
import 'package:kreta_student/data/util.dart';
import 'package:intl/intl.dart';
import 'package:isar_community/isar.dart';
import 'package:kreta_student/kreta_student.dart';
import 'package:flutter/material.dart';

import 'package:firka_common/ui/theme/style.dart';

class OmissionBar extends StatelessWidget {
  /// When set, draws these segments instead of reading the Isar cache.
  final List<OmissionState?>? previewSegments;

  /// Renders from this style instead of the global one, so a preview can
  /// show a theme the user has not applied.
  final FirkaStyle? style;

  const OmissionBar({super.key, this.previewSegments, this.style});

  static Color stateToColor(OmissionCacheModel? o, [FirkaStyle? style]) {
    return stateColor(o?.state, style);
  }

  static Color stateColor(OmissionState? state, [FirkaStyle? style]) {
    final s = style ?? appStyle;
    if (state == null) {
      return s.colors.a15p;
    }
    switch (state) {
      case OmissionState.excused:
        return s.colors.accent;
      case OmissionState.unexcused:
        return s.colors.errorAccent;
      default:
        return s.colors.warningAccent;
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = this.style ?? appStyle;
    DateTime now = timeNow();
    DateTime startOfTheYear = now.getFirstSchoolDay();

    late final List<Color> segmentColors;
    if (previewSegments != null) {
      segmentColors = previewSegments!
          .map((s) => stateColor(s, style))
          .toList();
    } else {
      final dates = initData.client!.cache
          .getTimeTable()
          .between(startOfTheYear, now)
          .findAllSync()
          .map((l) => l.start.getMidnight())
          .toSet();

      final omittedDates = initData.client!.cache
          .getOmissions()
          .findAllSync()
          .groupList((o) => o.lesson.loadAndGet()!.start);

      segmentColors = dates
          .map((i) => stateToColor(omittedDates[i]?.firstOrNull, style))
          .toList();
    }

    if (segmentColors.isEmpty) {
      segmentColors.add(stateColor(null, style));
    }

    final bar = ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Row(
        children: segmentColors
            .map(
              (color) => Expanded(child: Container(height: 12, color: color)),
            )
            .toList(),
      ),
    );

    return FirkaCard.single(
      style: style,
      margin: EdgeInsets.zero,
      padding: EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 8,
        children: [
          bar,
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                DateFormat.MMMM(
                  initData.l10n.localeName,
                ).format(startOfTheYear).firstUpper(),
                style: style.fonts.B_14R.copyWith(
                  color: style.colors.textSecondary,
                ),
              ),
              Text(
                initData.l10n.now,
                style: style.fonts.B_14R.copyWith(
                  color: style.colors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
