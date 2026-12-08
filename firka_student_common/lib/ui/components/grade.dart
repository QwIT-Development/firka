import 'package:firka_student_common/core/grade_helper.dart';
import 'package:kreta_student/data/models/grade_cache_model.dart';
import 'package:flutter/material.dart';

import 'package:firka_common/ui/theme/style.dart';

import 'package:firka_common/ui/components/filled_circle.dart';

class GradeWidget extends StatelessWidget {
  const GradeWidget(this.grade, {this.size = 36, this.style, super.key})
    : gradeValue = null,
      gradeWeight = null;

  const GradeWidget.gradeValue(
    this.gradeValue, {
    this.gradeWeight = 100,
    this.size = 36,
    this.style,
    super.key,
  }) : grade = null;

  final GradeCacheModel? grade;
  final double size;
  final int? gradeValue;
  final int? gradeWeight;

  /// Renders from this style instead of the global one, so a preview can
  /// show a theme the user has not applied.
  final FirkaStyle? style;

  @override
  Widget build(BuildContext context) {
    final style = this.style ?? appStyle;
    if (gradeValue != null && gradeValue != null) {
      return _buildNumericCircle(gradeValue!, gradeWeight!);
    }

    final g = grade!;

    if (g.numericValue == null) {
      final gradeColor = style.colors.accent;
      return FilledCircle(
        diameter: size,
        color: gradeColor.withAlpha(38),
        child: Text(
          '❝❠',
          style: style.fonts.B_16SB.copyWith(color: gradeColor),
        ),
      );
    }

    if (g.isInPercentage()) {
      final gradeColor = style.colors.accent;
      return FilledCircle(
        diameter: size,
        color: gradeColor.withAlpha(38),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              g.numericValue!.toString(),
              style: style.fonts.P_14.copyWith(color: gradeColor),
            ),
            Text('%', style: style.fonts.P_12.copyWith(color: gradeColor)),
          ],
        ),
      );
    }

    return _buildNumericCircle(g.numericValue!, g.weightPercentage ?? 100);
  }

  Widget _buildNumericCircle(int value, int weight) {
    final style = this.style ?? appStyle;
    final gradeColor = getGradeColor(value, style: style);
    final textStyle = style.fonts.H_H1.copyWith(
      color: gradeColor,
      fontSize: size * 0.75,
    );
    final text = Text(value.toString(), style: textStyle);

    if (weight > 100) {
      final circle_size = size * 0.8;
      final circle = FilledCircle(
        diameter: circle_size,
        color: gradeColor.withAlpha(38),
        child: SizedBox(),
      );
      return SizedBox(
        width: size,
        height: size,
        child: Stack(
          children: [
            Transform.translate(
              offset: Offset(size - circle_size, 0),
              child: circle,
            ),
            Transform.translate(
              offset: Offset(0, size - circle_size),
              child: circle,
            ),
            Center(child: text),
          ],
        ),
      );
    }

    return FilledCircle(
      diameter: size,
      color: gradeColor.withAlpha(38),
      child: text,
    );
  }
}
