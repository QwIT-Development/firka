import 'dart:async';
import 'package:firka/core/settings/settings_repository.dart';

import 'package:kreta_student/data/models/subject_cache_model.dart';
import 'package:kreta_student/data/util.dart';
import 'package:isar_community/isar.dart';
import 'package:firka_common/ui/components/firka_card.dart';
import 'package:firka_student_common/core/grade_helper.dart';
import 'package:firka_student_common/core/subject_overrides.dart';
import 'package:firka/core/news.dart';
import 'package:firka_common/ui/shared/back_header.dart';
import 'package:firka/ui/phone/widgets/grade_chart.dart';
import 'package:firka/ui/phone/widgets/grade_summary_bar.dart';
import 'package:firka_student_common/ui/shared/grade_small_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:firka_common/core/state/firka_state.dart';
import 'package:firka/app/app_state.dart';
import 'package:firka/core/last_seen_helper.dart';
import 'package:firka/core/bloc/home_refresh_cubit.dart';
import 'package:firka_common/ui/theme/style.dart';
import 'package:firka/core/settings.dart';
import 'package:firka_common/ui/components/firka_icon_button.dart';
import 'package:firka/ui/phone/screens/settings/settings_screen.dart';
import 'package:firka_common/ui/shared/firka_icon.dart';
import 'package:majesticons_flutter/majesticons_flutter.dart';

class HomeGradesScreen extends StatefulWidget {
  final AppInitialization data;

  /// Opened from "Több" over the whole screen, with a back header
  final bool pushed;

  const HomeGradesScreen(this.data, {this.pushed = false, super.key});

  @override
  State<StatefulWidget> createState() => _HomeGradesScreen();
}

class _HomeGradesScreen extends FirkaState<HomeGradesScreen> {
  /// Your average fills its pill, the class average only outlines it
  Widget _averageTile(String label, double? value, {required bool filled}) {
    final color = value == null
        ? appStyle.colors.textSecondary
        : getGradeColor(value);
    return FirkaCard.single(
      height: 99,
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
      child: Column(
        spacing: 8,
        children: [
          Text(
            label,
            style: appStyle.fonts.B_16SB.apply(
              color: appStyle.colors.textPrimary,
            ),
          ),
          Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: filled && value != null ? color.withAlpha(38) : null,
              border: filled ? null : Border.all(color: color),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              value?.toStringAsFixed(2) ?? "-",
              style: appStyle.fonts.H_H2.apply(color: color),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<HomeRefreshCubit, HomeRefreshState>(
      listenWhen: (previous, current) =>
          current.refreshTrigger != previous.refreshTrigger,
      listener: (context, state) {
        setState(() {});
      },
      child: _buildContent(context),
    );
  }

  Widget _buildContent(BuildContext context) {
    final allGrades = LastSeenHelper.openedGrades(
      widget.data.settings.selectedAccountKey,
      widget.data.client!.cache.getGrades().findAllSync(),
    );

    final subjectAverage = allGrades.getSubjectAverage();
    final roundedSubjectAverage = allGrades.getRoundedSubjectAverage();
    final classAverages = widget.data.client!.cache
        .getClassAverages()
        .findAllSync();

    double? classAverage = classAverages.isNotEmpty
        ? classAverages.map((c) => c.classAverage).reduce((f, s) => f + s) /
              classAverages.length
        : null;

    final List<SubjectCacheModel> subjects = widget.data.client!.cache
        .getSubjects()
        .findAllSync();
    final List<Widget> gradeCards = [];

    for (var subject
        in subjects.toList()
          ..sort((s1, s2) => s1.displayName.compareTo(s2.displayName))) {
      gradeCards.add(
        GestureDetector(
          child: GradeSmallCard(
            allGrades.getAverageBySubject(subject),
            subject.classAverage.loadAndGet()?.classAverage,
            subject,
          ),
          onTap: () {
            context.go('/grades/subject', extra: subject);
          },
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(left: 20.0, right: 20.0, top: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: widget.pushed
                    ? BackHeader(widget.data.l10n.subjects)
                    : Text(
                        headingText(widget.data.l10n.subjects),
                        style: appStyle.fonts.H_H2.apply(
                          color: appStyle.colors.textPrimary,
                        ),
                      ),
              ),
              FirkaIconButton(
                onTap: () => showSettingsSheet(
                  context,
                  MediaQuery.of(context).size.height * 0.4,
                  widget.data,
                  gradesSheetTree(widget.data.l10n),
                ),
                child: FirkaIconWidget(
                  FirkaIconType.majesticons,
                  Majesticon.settingsCogSolid,
                  size: 20.0,
                  color: appStyle.colors.accent,
                ),
              ),
            ],
          ),
          SizedBox(height: 24),
          GradeChartWithInteraction(grades: allGrades),
          SizedBox(height: 10),
          GradeSummaryBar(grades: allGrades, l10n: widget.data.l10n),
          SizedBox(height: 20),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () {
                unawaited(showNewNews());
                return widget.data.client!.pullRefresh(
                  () => widget.data.client!.getGrades(),
                );
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  Text(
                    widget.data.l10n.your_subjects,
                    style: appStyle.fonts.B_16SB.apply(
                      color: appStyle.colors.textSecondary,
                    ),
                  ),
                  SizedBox(height: 16),
                  Column(
                    spacing: 16,
                    mainAxisSize: MainAxisSize.min,
                    children: gradeCards,
                  ),
                  SizedBox(height: 20),
                  Text(
                    widget.data.l10n.data,
                    style: appStyle.fonts.B_16SB.apply(
                      color: appStyle.colors.textSecondary,
                    ),
                  ),
                  SizedBox(height: 10),
                  Row(
                    spacing: 10,
                    children: [
                      Expanded(
                        child: _averageTile(
                          widget.data.l10n.subject_avg,
                          subjectAverage,
                          filled: true,
                        ),
                      ),
                      Expanded(
                        child: _averageTile(
                          widget.data.l10n.class_avg,
                          classAverage,
                          filled: false,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 10),
                  FirkaCard(
                    height: 52,
                    margin: EdgeInsets.zero,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    left: [
                      Text(
                        widget.data.l10n.subject_avg_rounded,
                        style: appStyle.fonts.B_16SB.apply(
                          color: appStyle.colors.textPrimary,
                        ),
                      ),
                    ],
                    right: [
                      Text(
                        roundedSubjectAverage?.toStringAsFixed(2) ?? "-",
                        style: appStyle.fonts.B_14R.apply(
                          color: roundedSubjectAverage == null
                              ? appStyle.colors.textPrimary
                              : getGradeColor(roundedSubjectAverage),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
