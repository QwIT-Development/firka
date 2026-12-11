import 'package:firka/ui/components/dave_refresh.dart';
import 'package:firka/ui/phone/widgets/tt_header.dart';
import 'package:firka/core/extensions.dart';
import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/core/settings/settings_schema.dart';
import 'package:firka_common/core/debug_helper.dart';
import 'package:firka_common/data/models/lesson_cache_model.dart';
import 'package:firka_common/ui/components/firka_card.dart';
import 'package:firka/app/app_state.dart';
import 'package:firka/ui/theme/style.dart';
import 'package:flutter/material.dart';
import 'package:firka/ui/shared/dave_mascot.dart';
import 'package:firka/core/day_notes.dart';
import 'package:firka/ui/components/firka_popup.dart';
import 'package:firka/ui/shared/firka_icon.dart';
import 'package:majesticons_flutter/majesticons_flutter.dart';

import 'lesson.dart';

class TimeTableDayWidget extends StatelessWidget {
  final List<LessonCacheModel> lessons;
  final List<LessonCacheModel> events;
  final Future<void> Function()? onRefresh;

  /// The student's own notes and tests on this day
  final List<DayNote> notes;
  final DateTime? day;

  /// Renders from this style instead of the global one, so a preview can
  /// show a theme the user has not applied.
  final FirkaStyle? style;

  const TimeTableDayWidget(
    this.lessons,
    this.events, {
    this.onRefresh,
    this.notes = const [],
    this.day,
    this.style,
    super.key,
  });

  static String simplifyEventName(String e) {
    return e
        .replaceAll(" (Nem órarendi nap)", "")
        .replaceAll(" (Hétfő)", "")
        .replaceAll(" (Kedd)", "")
        .replaceAll(" (Szerda)", "")
        .replaceAll(" (Csütörtök)", "")
        .replaceAll(" (Péntek)", "")
        .replaceAll(" (Szombat)", "")
        .replaceAll(" (Vasárnap)", "")
        .replaceAll(
          "Tanítás nélküli munkanap",
          initData.l10n.tt_non_instructional_day,
        )
        .replaceAll("Munkaszüneti nap", initData.l10n.tt_public_holiday)
        .replaceAll("Tavaszi szünet", initData.l10n.tt_spring_break)
        .replaceAll("Téli szünet", initData.l10n.tt_winter_break)
        .replaceAll("Őszi szünet", initData.l10n.tt_autumn_break)
        .replaceAll("Tanítási nap", initData.l10n.tt_instructional_day)
        .replaceAll("Első félév vége", initData.l10n.tt_first_semester_end)
        .replaceAll("Ünnepnap", initData.l10n.tt_holiday)
        .replaceAll("Pihenőnap", initData.l10n.tt_rest_day)
        .replaceAll(
          "Első tanítási nap",
          initData.l10n.tt_first_instructional_day,
        )
        .replaceAll(
          "Utolsó tanítási nap",
          initData.l10n.tt_last_instructional_day,
        )
        .replaceAll(
          "Utolsó tanítási nap a végzős évfolyamokon",
          initData.l10n.tt_last_instructional_day_graduates,
        )
        .replaceAll("Egész napos kirándulás", initData.l10n.tt_full_day_trip)
        .replaceAll("negyedév vége", initData.l10n.tt_quarter_end);
  }

  @override
  Widget build(BuildContext context) {
    final style = this.style ?? appStyle;
    if (lessons.isEmpty) {
      return DaveRefresh(
        onRefresh: onRefresh ?? () async {},
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(
            top: 20 + 70 + 16 + 20 + ttHeaderExtra,
            left: 20,
            right: 20,
          ),
          children: [
            if (notes.isNotEmpty) _notesSection(context, style, const []),
            SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.45,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const DaveMascot(width: 40, height: 40),
                  SizedBox(height: 12),
                  Text(
                    initData.l10n.tt_no_classes_l1,
                    style: style.fonts.B_16R.apply(
                      color: style.colors.textSecondary,
                    ),
                  ),
                  Text(
                    initData.l10n.tt_no_classes_l2,
                    style: style.fonts.B_16R.apply(
                      color: style.colors.textSecondary,
                    ),
                  ),
                  if (events.isNotEmpty)
                    ...events.map(
                      (event) => Center(
                        child: Text(
                          simplifyEventName(event.name),
                          style: style.fonts.B_16R.apply(
                            color: style.colors.textSecondary,
                          ),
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

    List<Widget> ttLessons = List.empty(growable: true);
    // The day's notes sit 20 above the lessons, which the list below
    // already spaces 16, hence the extra 4
    if (events.isNotEmpty || notes.isNotEmpty) {
      ttLessons.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: _notesSection(context, style, events),
        ),
      );
    }

    var showBreak = Settings.ttToastBreaks.value;

    for (var i = 0; i < lessons.length; i++) {
      var lesson = lessons[i];
      var nextLesson = lessons.length > i + 1 ? lessons[i + 1] : null;
      ttLessons.add(
        LessonWidget(
          initData,
          lesson,
          style: this.style,
          compact: Settings.ttCompact.value,
          active: timeNow().isBetween(
            i > 0 ? lessons[i - 1].end : lesson.start,
            lesson.end,
          ),
        ),
      );

      if (!showBreak || nextLesson == null) {
        continue;
      }

      var breakMins = nextLesson.start.difference(lesson.end).inMinutes;
      ttLessons.add(
        FirkaCard(
          style: style,
          color: style.colors.cardTranslucent,
          margin: EdgeInsets.all(0),
          padding: EdgeInsets.symmetric(vertical: 11, horizontal: 16),
          shadow: false,
          left: [
            Text(
              initData.l10n.breakTxt,
              style: style.fonts.B_14SB.copyWith(
                color: style.colors.textSecondary,
              ),
            ),
          ],
          right: [
            Text(
              "$breakMins ${breakMins > 1 ? initData.l10n.starting_min_plural : initData.l10n.starting_min}",
              style: style.fonts.B_14R.copyWith(
                color: style.colors.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.only(
        top: 20 + 70 + 16 + 20 + ttHeaderExtra,
        left: 20,
        right: 20,
      ),
      child: DaveRefresh(
        onRefresh: onRefresh ?? () async {},
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          separatorBuilder: (context, index) =>
              SizedBox(height: Settings.ttCompact.value ? 10 : 16),
          itemBuilder: (context, index) {
            if (ttLessons.length == index) {
              return SizedBox(height: 55);
            }
            return ttLessons[index];
          },
          itemCount: ttLessons.length + 1,
        ),
      ),
    );
  }

  /// "Jegyzetek": the day's events from KRÉTA and the student's own notes.
  Widget _notesSection(
    BuildContext context,
    FirkaStyle style,
    List<LessonCacheModel> events,
  ) {
    Widget card(Widget child, {VoidCallback? onLongPress}) => GestureDetector(
      onLongPress: onLongPress,
      child: FirkaCard.single(
        style: style,
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.all(12),
        child: child,
      ),
    );
    final text = style.fonts.B_16R.apply(color: style.colors.textPrimary);
    return _Collapsible(
      title: initData.l10n.tt_notes,
      style: style,
      children: [
        for (final event in events)
          card(Text(simplifyEventName(event.name), style: text)),
        for (final note in notes)
          card(
            Row(
              spacing: 8,
              children: [
                FirkaIconWidget(
                  FirkaIconType.majesticons,
                  note.test
                      ? Majesticon.editPen4Solid
                      : note.homework
                      ? Majesticon.homeSolid
                      : Majesticon.noteTextSolid,
                  size: 16,
                  color: style.colors.accent,
                ),
                Expanded(
                  child: Text(
                    note.subject != null
                        ? "${note.subject}: ${note.text}"
                        : note.text,
                    style: text,
                  ),
                ),
              ],
            ),
            onLongPress: day == null
                ? null
                : () => _confirmDelete(context, note),
          ),
      ],
    );
  }

  Future<void> _confirmDelete(BuildContext context, DayNote note) {
    final l10n = initData.l10n;
    return showFirkaPopup<void>(
      context,
      icon: Majesticon.deleteBinSolid,
      title: l10n.tt_note_delete,
      subtitle: note.text,
      children: [
        popupButton(
          label: l10n.tt_note_delete_confirm,
          color: appStyle.colors.errorCard,
          onTap: () {
            removeDayNote(day!, note);
            Navigator.of(context, rootNavigator: true).pop();
          },
        ),
        const SizedBox(height: 8),
        popupButton(
          label: l10n.cancel,
          color: appStyle.colors.buttonSecondaryFill,
          onTap: () => Navigator.of(context, rootNavigator: true).pop(),
        ),
      ],
    );
  }
}

/// A small header that folds the list under it away.
class _Collapsible extends StatefulWidget {
  final String title;
  final FirkaStyle style;
  final List<Widget> children;

  const _Collapsible({
    required this.title,
    required this.style,
    required this.children,
  });

  @override
  State<_Collapsible> createState() => _CollapsibleState();
}

class _CollapsibleState extends State<_Collapsible> {
  var _open = true;

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _open = !_open),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  headingText(widget.title),
                  style: style.fonts.H_14px.apply(
                    color: style.colors.textSecondary,
                  ),
                ),
              ),
              AnimatedRotation(
                turns: _open ? 0 : -0.25,
                duration: const Duration(milliseconds: 200),
                child: FirkaIconWidget(
                  FirkaIconType.majesticons,
                  Majesticon.chevronDownLine,
                  size: 20,
                  color: style.colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: _open
              ? Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 10,
                    children: widget.children,
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}
