import 'package:firka_common/core/extensions.dart';
import 'package:firka_common/data/models/subject_cache_model.dart';
import 'package:flutter/material.dart';

import 'package:firka_common/ui/components/firka_card.dart';
import 'package:firka_common/core/grade_helper.dart';
import 'package:firka_common/ui/shared/class_icon.dart';
import 'package:firka_common/ui/theme/style.dart';

class GradeSmallCard extends StatelessWidget {
  final double? studentAverage;
  final double? classAverage;
  final SubjectCacheModel subject;

  /// Renders from this style instead of the global one, so a preview can
  /// show a theme the user has not applied.
  final FirkaStyle? style;

  GradeSmallCard(
    this.studentAverage,
    this.classAverage,
    this.subject, {
    this.style,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final style = this.style ?? appStyle;
    return FirkaCard.single(
      style: style,
      height: 52,
      padding: EdgeInsets.symmetric(horizontal: 16),
      margin: EdgeInsets.all(0),
      child: Row(
        spacing: 8,
        children: [
          ClassIconWidget(
            subject: subject,
            color: style.colors.accent,
            size: 20,
          ),
          Expanded(
            child: Text(
              subject.name.firstUpper(),
              style: style.fonts.B_16SB.apply(
                color: style.colors.textPrimary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (classAverage != null)
            Container(
              width: 48,
              height: 26,
              decoration: ShapeDecoration(
                color: Colors.transparent,
                shape: RoundedRectangleBorder(
                  side: BorderSide(color: getGradeColor(classAverage!, style: style)),
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Center(
                child: Text(
                  classAverage!.toStringAsFixed(2),
                  style: style.fonts.B_16R.apply(
                    color: getGradeColor(classAverage!, style: style),
                  ),
                ),
              ),
            ),
          if (studentAverage != null)
            Container(
              width: 48,
              height: 26,
              decoration: ShapeDecoration(
                color: getGradeColor(studentAverage!, style: style).withAlpha(38),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Center(
                child: Text(
                  studentAverage!.toStringAsFixed(2),
                  style: style.fonts.B_16R.apply(
                    color: getGradeColor(studentAverage!, style: style),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
