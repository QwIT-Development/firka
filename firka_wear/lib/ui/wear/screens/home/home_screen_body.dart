part of 'home_screen.dart';

class _HeroMessage extends StatelessWidget {
  final String text;
  final double height;

  const _HeroMessage(this.text, this.height);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Center(
        child: Text(
          text,
          style: wearStyle.fonts.H_18px.apply(
            color: wearStyle.colors.textPrimary,
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

class _LessonHero extends StatelessWidget {
  final double height;

  /// Lesson number shown along the top edge, null during a break.
  final String? title;

  /// Subject whose icon is shown, null during a break.
  final String? subjectName;
  final String heading;
  final String timeLeft;
  final LessonCacheModel? next;

  const _LessonHero({
    required this.height,
    required this.heading,
    required this.timeLeft,
    required this.next,
    this.title,
    this.subjectName,
  });

  @override
  Widget build(BuildContext context) {
    final textStyle = wearStyle.fonts.B_12R.apply(
      color: wearStyle.colors.textPrimary,
    );

    return SizedBox(
      height: height,
      child: Stack(
        children: [
          if (title != null)
            Center(
              child: ArcText(
                radius: height / 2 * 0.9,
                startAngle: pi / 180,
                startAngleAlignment: StartAngleAlignment.center,
                text: title!,
                textStyle: wearStyle.fonts.H_12px.apply(
                  color: wearStyle.colors.secondary,
                ),
                placement: Placement.inside,
              ),
            ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (subjectName != null) ...[
                  // Overrides are not synced and this subject has no cacheKey.
                  ClassIconWidget.icon(
                    getIconTypeByName(subjectName!),
                    color: wearStyle.colors.accent,
                    size: 16,
                  ),
                  const SizedBox(height: 8),
                ],
                Text(
                  heading,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: wearStyle.fonts.H_14px.apply(
                    color: wearStyle.colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(timeLeft, style: textStyle),
                if (next != null) ...[
                  const SizedBox(height: 15),
                  Text(
                    '→ ${next!.name}, ${next!.roomName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textStyle,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NoSchoolHero extends StatelessWidget {
  final double height;
  final DateTime now;

  const _NoSchoolHero({required this.height, required this.now});

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();

    return SizedBox(
      height: height,
      child: Column(
        children: [
          const SizedBox(height: 12),
          Text(
            DateFormat.MMMd(locale).format(now).firstUpper(),
            style: wearStyle.fonts.H_12px.apply(
              color: wearStyle.colors.textTertiary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            DateFormat.EEEE(locale).format(now).firstUpper(),
            style: wearStyle.fonts.H_14px.apply(
              color: wearStyle.colors.textPrimary,
            ),
          ),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Text(
                  AppLocalizations.of(context)!.noClasses,
                  textAlign: TextAlign.center,
                  style: wearStyle.fonts.B_12R.apply(
                    color: wearStyle.colors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 6),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: wearStyle.fonts.H_12px.apply(
          color: wearStyle.colors.textPrimary,
        ),
      ),
    );
  }
}

/// Puts the list gap under a card.
class _Spaced extends StatelessWidget {
  final Widget child;

  const _Spaced(this.child);

  @override
  Widget build(BuildContext context) {
    return Padding(padding: const EdgeInsets.only(bottom: 6), child: child);
  }
}

class _Card extends StatelessWidget {
  final EdgeInsets padding;
  final Widget child;

  const _Card({required this.padding, required this.child});

  @override
  Widget build(BuildContext context) {
    return _Spaced(
      Container(
        padding: padding,
        decoration: BoxDecoration(
          color: wearStyle.colors.card,
          borderRadius: BorderRadius.circular(16),
        ),
        child: child,
      ),
    );
  }
}

class _PastLessonCard extends StatelessWidget {
  final LessonCacheModel lesson;

  const _PastLessonCard(this.lesson);

  @override
  Widget build(BuildContext context) {
    return _Card(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          ClassIconWidget.icon(
            getIconTypeByName(lesson.name),
            color: wearStyle.colors.accent,
            size: 14,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              lesson.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: wearStyle.fonts.H_12px.apply(
                color: wearStyle.colors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GradeCard extends StatelessWidget {
  final GradeCacheModel grade;

  const _GradeCard(this.grade);

  @override
  Widget build(BuildContext context) {
    final subject = grade.subject.value;

    return _Card(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GradeWidget(grade, size: 24, style: wearStyle),
          const SizedBox(height: 6),
          Text(
            grade.topic ?? grade.type,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: wearStyle.fonts.H_14px.apply(
              color: wearStyle.colors.textPrimary,
            ),
          ),
          if (subject != null) ...[
            const SizedBox(height: 6),
            Text(
              subject.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: wearStyle.fonts.B_12R.apply(
                color: wearStyle.colors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TestCard extends StatelessWidget {
  final LessonCacheModel lesson;

  const _TestCard(this.lesson);

  @override
  Widget build(BuildContext context) {
    final test = lesson.test.value!;

    return _Card(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            (test.topic ?? test.method).firstUpper(),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: wearStyle.fonts.H_16px.apply(
              color: wearStyle.colors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            lesson.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: wearStyle.fonts.B_12R.apply(
              color: wearStyle.colors.textSecondary,
            ),
          ),
          if (test.topic != null) ...[
            const SizedBox(height: 4),
            Text(
              test.method.firstUpper(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: wearStyle.fonts.B_12R.apply(
                color: wearStyle.colors.textTertiary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Stands in for grades the phone keeps hidden until they are revealed in its
/// surprise screen, like the phone's new grades card.
class _SurpriseGradesCard extends StatelessWidget {
  static const _icon = 'assets/images/surprise_grades/play_card_star.svg';

  const _SurpriseGradesCard();

  @override
  Widget build(BuildContext context) {
    final accent = wearStyle.colors.accent;

    return _Card(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accent.withAlpha(38),
              shape: BoxShape.circle,
            ),
            child: SvgPicture.asset(
              _icon,
              width: 20,
              height: 20,
              color: accent,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            AppLocalizations.of(context)!.new_grades_card,
            style: wearStyle.fonts.H_14px.apply(
              color: wearStyle.colors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
