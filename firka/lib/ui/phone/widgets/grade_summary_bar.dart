import 'package:firka_common/ui/components/firka_card.dart';
import 'package:firka_student_common/core/grade_helper.dart';
import 'package:kreta_student/data/models/grade_cache_model.dart';
import 'package:firka_student_common/ui/components/grade.dart';
import 'package:firka_common/ui/shared/firka_icon.dart';
import 'package:flutter/material.dart';
import 'package:majesticons_flutter/majesticons_flutter.dart';

import 'package:firka_common/l10n/app_localizations.dart';
import 'package:firka_common/ui/theme/style.dart';

class GradeSummaryBar extends StatefulWidget {
  final List<GradeCacheModel> grades;
  final AppLocalizations l10n;
  final bool showAverage;

  /// Renders from this style instead of the global one, so a preview can
  /// show a theme the user has not applied.
  final FirkaStyle? style;

  const GradeSummaryBar({
    this.style,
    super.key,
    required this.grades,
    required this.l10n,
    this.showAverage = false,
  });

  @override
  State<GradeSummaryBar> createState() => _GradeSummaryBarState();
}

class _GradeSummaryBarState extends State<GradeSummaryBar> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final style = widget.style ?? appStyle;
    final (total, countsByGrade) = widget.grades.getGradeDistribution();
    final averageText = widget.showAverage
        ? (widget.grades.getAverage() ?? 0).toStringAsFixed(2)
        : '';
    final bar = ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Row(
        children: List.generate(5, (i) {
          final flex = total > 0 ? countsByGrade[i] : 1;
          return Expanded(
            flex: flex,
            child: Container(
              height: 12,
              color: getGradeColor(i + 1, style: style),
            ),
          );
        }),
      ),
    );

    return GestureDetector(
      onTap: () => setState(() => _expanded = !_expanded),
      child: FirkaCard.single(
        style: style,
        margin: EdgeInsets.zero,
        padding: EdgeInsets.symmetric(horizontal: 16),
        height: _expanded ? 115 : 52,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 12,
          children: [
            Row(
              spacing: 12,
              children: [
                Text(
                  widget.showAverage
                      ? '${widget.l10n.gradesCount(total)} ($averageText)'
                      : widget.l10n.gradesCount(total),
                  style: style.fonts.B_16SB.apply(
                    color: style.colors.textPrimary,
                  ),
                ),
                Expanded(child: _expanded ? SizedBox() : bar),
                FirkaIconWidget(
                  FirkaIconType.majesticons,
                  _expanded
                      ? Majesticon.chevronUpLine
                      : Majesticon.chevronDownLine,
                  color: style.colors.textPrimary,
                  size: 24,
                ),
              ],
            ),
            if (_expanded) ...[
              bar,
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(5, (i) {
                  final grade = i + 1;
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: [
                      GradeWidget.gradeValue(style: style, grade, size: 27),
                      Text(
                        countsByGrade[i].toString(),
                        style: style.fonts.B_16SB.apply(
                          color: style.colors.textPrimary,
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
