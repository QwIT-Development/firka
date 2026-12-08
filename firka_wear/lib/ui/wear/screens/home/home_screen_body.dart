part of 'home_screen.dart';

/// The phone sends the icon the student picked, older phones none.
ClassIcon? _iconOf(LessonCacheModel lesson) =>
    lesson.syncedIcon ?? getIconTypeByName(lesson.name);

/// Cancelled by KRÉTA or excused on the phone, shown dimmed.
bool _dismissed(LessonCacheModel lesson) =>
    lesson.isCancelled || lesson.isExcused;

/// Dismissed lessons get the error color, like on the phone.
Color _iconColor(LessonCacheModel lesson) =>
    _dismissed(lesson) ? wearStyle.colors.errorAccent : wearStyle.colors.accent;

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

  /// The running lesson, whose icon is shown, null during a break.
  final LessonCacheModel? lesson;
  final String heading;
  final String timeLeft;
  final LessonCacheModel? next;

  const _LessonHero({
    required this.height,
    required this.heading,
    required this.timeLeft,
    required this.next,
    this.title,
    this.lesson,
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
                if (lesson != null) ...[
                  ClassIconWidget.icon(
                    _iconOf(lesson!),
                    color: _iconColor(lesson!),
                    size: 16,
                  ),
                  const SizedBox(height: 8),
                ],
                Text(
                  heading,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: wearStyle.fonts.H_14px.apply(
                    color: lesson != null && _dismissed(lesson!)
                        ? wearStyle.colors.textSecondary
                        : wearStyle.colors.textPrimary,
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

/// One lesson of today on a screen of its own, like the heroes.
class _LessonPage extends StatelessWidget {
  final double height;
  final LessonCacheModel lesson;
  final int number;
  final bool past;

  const _LessonPage({
    required this.height,
    required this.lesson,
    required this.number,
    required this.past,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final time = DateFormat.Hm(Localizations.localeOf(context).toString());
    final primary = past || _dismissed(lesson)
        ? wearStyle.colors.textSecondary
        : wearStyle.colors.textPrimary;

    return SizedBox(
      height: height,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.wearTitle(number),
                style: wearStyle.fonts.H_12px.apply(
                  color: wearStyle.colors.secondary,
                ),
              ),
              const SizedBox(height: 8),
              ClassIconWidget.icon(
                _iconOf(lesson),
                color: _iconColor(lesson),
                size: 16,
              ),
              const SizedBox(height: 8),
              Text(
                lesson.name,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: wearStyle.fonts.H_18px.apply(color: primary),
              ),
              if (lesson.roomName?.isNotEmpty ?? false) ...[
                const SizedBox(height: 4),
                Text(
                  lesson.roomName!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: wearStyle.fonts.B_12R.apply(
                    color: wearStyle.colors.textTertiary,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                '${time.format(lesson.start)} - ${time.format(lesson.end)}',
                style: wearStyle.fonts.B_12R.apply(color: primary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A later day of the week: one small card holding all of that day's lessons.
class _DayCard extends StatelessWidget {
  static const _rowHeight = 20.0;
  static const _gap = 6.0;
  static const _padding = 8.0;
  static const _sidePadding = 12.0;
  static const _edgeInset = _listPadding + _sidePadding;
  static const _minRowWidth = 96.0;

  final String title;
  final List<LessonCacheModel> lessons;

  const _DayCard({required this.title, required this.lessons});

  /// Side inset of row [i] (0 is the title) that keeps it inside the round
  /// screen when the card is centered, leaving [_minRowWidth] for its text
  /// when the card is taller than the screen.
  double _inset(int i, double width) {
    final rows = lessons.length + 1;
    final cardHeight = _padding * 2 + rows * _rowHeight + (rows - 1) * _gap;
    final center = _padding + i * (_rowHeight + _gap) + _rowHeight / 2;
    final dy = (center - cardHeight / 2).abs() + _rowHeight / 2;
    final r = width / 2 - 6;
    final half = sqrt(max(r * r - dy * dy, 0));
    final maxInset = max((width - 2 * _edgeInset - _minRowWidth) / 2, 0.0);
    return (width / 2 - half - _edgeInset).clamp(0.0, maxInset);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    Widget row(int i, Widget child) => Padding(
      padding: EdgeInsets.only(
        top: i == 0 ? 0 : _gap,
        left: _inset(i, width),
        right: _inset(i, width),
      ),
      child: SizedBox(height: _rowHeight, child: child),
    );

    return _Card(
      padding: const EdgeInsets.symmetric(
        horizontal: _sidePadding,
        vertical: _padding,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          row(
            0,
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                title,
                style: wearStyle.fonts.H_12px.apply(
                  color: wearStyle.colors.secondary,
                ),
              ),
            ),
          ),
          for (var i = 0; i < lessons.length; i++)
            row(
              i + 1,
              Row(
                children: [
                  ClassIconWidget.icon(
                    _iconOf(lessons[i]),
                    color: _iconColor(lessons[i]),
                    size: 14,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      lessons[i].roomName == null ||
                              lessons[i].roomName!.isEmpty
                          ? lessons[i].name
                          : '${lessons[i].name}, ${lessons[i].roomName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: wearStyle.fonts.B_12R.apply(
                        color: _dismissed(lessons[i])
                            ? wearStyle.colors.textSecondary
                            : wearStyle.colors.textPrimary,
                      ),
                    ),
                  ),
                ],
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
