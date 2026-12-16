import 'package:confetti/confetti.dart';
import 'package:firka_common/data/models/lesson_cache_model.dart';
import 'package:firka_common/data/models/student_cache_model.dart';
import 'package:intl/intl.dart';
import 'package:firka/core/demo_mode.dart';
import 'package:firka/core/extensions.dart';
import 'package:firka/l10n/app_localizations.dart';
import 'package:firka/ui/shared/firka_icon.dart';
import 'package:flutter/material.dart';
import 'package:majesticons_flutter/majesticons_flutter.dart';

import 'package:firka/ui/theme/style.dart';
import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/core/settings/settings_schema.dart';

class WelcomeWidget extends StatefulWidget {
  final AppLocalizations l10n;
  final StudentCacheModel student;
  final List<LessonCacheModel> lessons;
  final DateTime now;

  /// Renders from this style instead of the global one, so a preview can
  /// show a theme the user has not applied.
  final FirkaStyle? style;

  const WelcomeWidget(
    this.l10n,
    this.now,
    this.student,
    this.lessons, {
    this.style,
    super.key,
  });

  @override
  State<WelcomeWidget> createState() => _WelcomeWidgetState();
}

class _WelcomeWidgetState extends State<WelcomeWidget> {
  FirkaStyle get style => widget.style ?? appStyle;

  late ConfettiController _controllerCenter;

  @override
  void initState() {
    super.initState();
    _controllerCenter = ConfettiController(
      duration: const Duration(seconds: 2),
    );

    final birthDate = DateFormat("MM-dd").format(widget.student.birthday);
    if (birthDate == DateFormat("MM-dd").format(widget.now)) {
      _controllerCenter.play();
    }
  }

  @override
  void dispose() {
    _controllerCenter.dispose();
    super.dispose();
  }

  Widget getIconForCycle(Cycle dayCycle) {
    switch (dayCycle) {
      case Cycle.morning:
        return FirkaIconWidget(
          FirkaIconType.majesticonsLocal,
          "sunSolid",
          color: style.colors.accent,
        );
      case Cycle.day:
        return FirkaIconWidget(
          FirkaIconType.majesticonsLocal,
          "parkSolidSchool",
          color: style.colors.accent,
        );
      case Cycle.afternoon:
        return FirkaIconWidget(
          FirkaIconType.majesticons,
          Majesticon.moonSolid,
          color: style.colors.accent,
        );
      case Cycle.night:
        return FirkaIconWidget(
          FirkaIconType.majesticons,
          Majesticon.moonSolid,
          color: style.colors.accent,
        );
    }
  }

  String getRawTitle(String name, Cycle dayCycle) {
    switch (dayCycle) {
      case Cycle.morning:
        return widget.l10n.good_morning(name);
      case Cycle.day:
        return widget.l10n.good_day(name);
      case Cycle.afternoon:
        return widget.l10n.good_afternoon(name);
      case Cycle.night:
        return widget.l10n.good_night(name);
    }
  }

  String getTitle(Cycle dayCycle) {
    var name = "";

    final studentName = shownName(widget.student.name);
    try {
      name = studentName.split(" ")[1];
    } catch (ex) {
      name = studentName;
    }
    // The nickname from the profile editor wins over the first name
    final nickname = Settings.profileNickname.value.trim();
    if (nickname.isNotEmpty) name = shownName(nickname);

    final birthDate = DateFormat("MM-dd").format(widget.student.birthday);
    final custom = Settings.welcomeTitle.value.trim();
    if (birthDate == DateFormat("MM-dd").format(widget.now)) {
      return widget.l10n.happy_birthday(name);
    } else if (custom.isNotEmpty) {
      return custom.replaceAll('{name}', name);
    } else if (widget.lessons.length > 1 &&
        widget.now.isBefore(widget.lessons.first.start)) {
      return getRawTitle(name, dayCycle);
    } else {
      return getRawTitle(name, dayCycle);
    }
  }

  String getSubtitle(Cycle dayCycle) {
    final now = widget.now;
    final lessons = widget.lessons;
    final l10n = widget.l10n;

    if (lessons.isEmpty) {
      return now.format(l10n, FormatMode.welcome);
    } else {
      if (now.isBefore(lessons.first.start)) {
        return now.format(l10n, FormatMode.welcome);
      }
      var lessonsLeft = lessons
          .where((lesson) => lesson.end.isAfter(now))
          .length;
      if (lessonsLeft < 1) {
        return l10n.tomorrow_subtitle;
      }
      if (lessonsLeft == 1) {
        return l10n.suffering_almost_over_subtitle;
      }
      if (lessonsLeft <= 3) {
        return l10n.n_left_subtitle(lessonsLeft);
      }

      return now.format(l10n, FormatMode.welcome);
    }
  }

  @override
  Widget build(BuildContext context) {
    var dayCycle = widget.now.getDayCycle();

    return Stack(
      alignment: Alignment.center,
      children: [
        ConfettiWidget(
          confettiController: _controllerCenter,
          blastDirectionality: BlastDirectionality.explosive,
          emissionFrequency: 0.05,
          numberOfParticles: 10,
          gravity: 0.4,
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            getIconForCycle(dayCycle),
            const SizedBox(height: 16.0),
            Text(
              headingText(getTitle(dayCycle)),
              textAlign: TextAlign.center,
              style: style.fonts.H_H2.copyWith(color: style.colors.textPrimary),
            ),
            const SizedBox(height: 4.0),
            Text(
              getSubtitle(dayCycle),
              textAlign: TextAlign.center,
              style: style.fonts.B_16R.copyWith(
                color: style.colors.textSecondary,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
