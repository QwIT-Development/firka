import 'dart:convert';

import 'package:firka/app/app_state.dart';
import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/core/settings/settings_schema.dart';
import 'package:firka_common/core/state/firka_state.dart';
import 'package:firka/ui/components/firka_popup.dart';
import 'package:firka/ui/phone/screens/settings/settings_metrics.dart';
import 'package:firka/ui/phone/screens/settings/settings_toggle.dart';
import 'package:firka_common/ui/shared/back_header.dart';
import 'package:firka_student_common/ui/shared/class_icon.dart';
import 'package:firka_common/ui/shared/firka_icon.dart';
import 'package:firka_common/ui/theme/style.dart';
import 'package:firka_student_common/core/icon_helper.dart';
import 'package:firka_student_common/core/subject_overrides.dart';
import 'package:kreta_student/data/models/subject_cache_model.dart';
import 'package:kreta_student/data/util.dart';
import 'package:firka_common/ui/components/firka_card.dart';
import 'package:flutter/material.dart';
import 'package:majesticons_flutter/majesticons_flutter.dart';
import 'package:firka/ui/components/common_bottom_sheets.dart';
import 'package:firka_common/core/extensions.dart';
import 'package:firka_common/data/database.dart';
import 'package:kreta_student/data/models/lesson_cache_model.dart';
import 'package:intl/intl.dart';
import 'package:isar_community/isar.dart';

/// One subject's rename, teacher rename, rounding, icon, notifications and
/// excusal.
class SubjectCustomizeScreen extends StatefulWidget {
  final AppInitialization data;
  final SubjectCacheModel subject;

  const SubjectCustomizeScreen(this.data, this.subject, {super.key});

  @override
  State<SubjectCustomizeScreen> createState() => _SubjectCustomizeScreenState();
}

class _SubjectCustomizeScreenState extends FirkaState<SubjectCustomizeScreen> {
  SubjectCacheModel get _subject => widget.subject;

  SubjectOverride get _override =>
      subjectOverrides.putIfAbsent(_subject.cacheKey, SubjectOverride.new);

  /// The subject's cached lessons, the weekly ones the excusal can pick
  List<LessonCacheModel> _lessons = const [];
  late final Future<void> _lessonsLoaded;

  @override
  void initState() {
    super.initState();
    _lessonsLoaded = isarInit.lessonCacheModels
        .filter()
        .subject((q) => q.cacheKeyEqualTo(_subject.cacheKey))
        .sortByStart()
        .findAll()
        .then((lessons) => _lessons = lessons);
  }

  /// Writes every subject's overrides back, which reloads them app wide
  Future<void> _save(void Function(SubjectOverride o) change) async {
    change(_override);
    await Settings.subjectOverrides.set(encodeSubjectOverrides());
    if (mounted) setState(() {});
  }

  String get _teacher {
    final teachers = _subject.teachers.loadAndGet();
    return teachers.isEmpty
        ? widget.data.l10n.unknown_teacher
        : teachers.first.name;
  }

  // "all" is the existing mute list, keyed by the subject's own name
  Set<String> get _muted {
    try {
      final decoded = jsonDecode(Settings.notifyMutedSubjects.value);
      if (decoded is List) return decoded.whereType<String>().toSet();
    } catch (_) {}
    return {};
  }

  Future<void> _setAll(bool on) async {
    final muted = _muted;
    on ? muted.remove(_subject.name) : muted.add(_subject.name);
    await Settings.notifyMutedSubjects.set(jsonEncode(muted.toList()));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.data.l10n;
    final allOn = !_muted.contains(_subject.name);

    return Scaffold(
      backgroundColor: appStyle.colors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 25, 20, 24),
          children: [
            // Same header as the list it was opened from, with the subject
            // as the page name
            BackHeader(_subject.displayName),
            const SizedBox(height: 20),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: settingsItemGap,
              children: [
                _row(
                  icon: Majesticon.editPen4Solid,
                  title: l10n.s_subj_rename,
                  onTap: () => _renamePopup(
                    icon: Majesticon.editPen4Solid,
                    title: l10n.s_subj_rename,
                    current: _override.name,
                    original: _subject.name,
                    onSave: (v) => _save((o) => o.name = v),
                  ),
                ),
                _row(
                  icon: Majesticon.tagSolid,
                  title: l10n.s_subj_rename_teacher,
                  onTap: () => _renamePopup(
                    icon: Majesticon.tagSolid,
                    title: l10n.s_subj_rename_teacher,
                    current: _override.teacher,
                    original: _teacher,
                    onSave: (v) => _save((o) => o.teacher = v),
                  ),
                ),
                _row(
                  icon: Majesticon.ruler2Solid,
                  title: l10n.s_subj_rounding,
                  value: (_override.rounding ?? 0.5).toStringAsFixed(2),
                  onTap: _roundingPopup,
                ),
              ],
            ),
            const SizedBox(height: 20),
            _label(l10n.s_subj_icon),
            const SizedBox(height: settingsItemGap),
            _iconPicker(),
            const SizedBox(height: 20),
            _label(l10n.s_notifications),
            const SizedBox(height: settingsItemGap),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: settingsItemGap,
              children: [
                _toggle(
                  icon: Majesticon.bellSolid,
                  title: l10n.s_subj_notify_all,
                  bold: true,
                  value: allOn,
                  onChanged: _setAll,
                ),
                for (final (kind, icon, title) in [
                  (
                    SubjectNotify.grades,
                    Majesticon.bookmarkSolid,
                    l10n.s_notif_grades,
                  ),
                  (
                    SubjectNotify.homeworkTests,
                    Majesticon.clipboardCheckSolid,
                    l10n.s_notif_homework_tests,
                  ),
                  (
                    SubjectNotify.absences,
                    Majesticon.timerSolid,
                    l10n.s_notif_absences,
                  ),
                  (
                    SubjectNotify.lessons,
                    Majesticon.distributeVerticalSolid,
                    l10n.s_notif_lessons,
                  ),
                ])
                  _toggle(
                    icon: icon,
                    title: title,
                    value: allOn && _override.notifies(kind),
                    onChanged: allOn
                        ? (on) => _save((o) => o.notify[kind] = on)
                        : null,
                  ),
              ],
            ),
            const SizedBox(height: 20),
            _label(l10n.s_subj_timetable),
            const SizedBox(height: settingsItemGap),
            _row(
              icon: Majesticon.timerSolid,
              title: l10n.s_subj_excuse,
              value: switch (_override.excusal?.kind) {
                null => l10n.s_subj_excuse_none,
                ExcusalKind.week => l10n.s_subj_excuse_week,
                ExcusalKind.abWeek => l10n.s_subj_excuse_ab,
                ExcusalKind.subject => l10n.s_subj_excuse_all,
              },
              onTap: _excusalSheet,
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Text(
      text,
      style: appStyle.fonts.B_16R.apply(color: appStyle.colors.textPrimary),
    );
  }

  Widget _row({
    Object? icon,
    required String title,
    String? value,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: FirkaCard.single(
        height: settingsItemHeight,
        margin: EdgeInsets.zero,
        padding: settingsItemPadding,
        child: Row(
          spacing: 12,
          children: [
            if (icon != null)
              FirkaIconWidget(
                FirkaIconType.majesticons,
                icon,
                size: 24,
                color: appStyle.colors.accent,
              ),
            Expanded(
              child: Text(
                title,
                style: appStyle.fonts.B_16SB.apply(
                  color: appStyle.colors.textPrimary,
                ),
              ),
            ),
            if (value != null)
              Text(
                value,
                style: appStyle.fonts.B_14R.apply(
                  color: appStyle.colors.textSecondary,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _toggle({
    Object? icon,
    required String title,
    required bool value,
    required ValueChanged<bool>? onChanged,
    bool bold = false,
  }) {
    return Opacity(
      // The single kinds do nothing while the subject is muted as a whole
      opacity: onChanged == null ? 0.5 : 1,
      child: FirkaCard.single(
        height: settingsItemHeight,
        margin: EdgeInsets.zero,
        padding: settingsItemPadding,
        child: Row(
          spacing: 12,
          children: [
            if (icon != null)
              FirkaIconWidget(
                FirkaIconType.majesticons,
                icon,
                size: 24,
                color: appStyle.colors.accent,
              ),
            Expanded(
              child: Text(
                title,
                style: (bold ? appStyle.fonts.B_16SB : appStyle.fonts.B_16R)
                    .apply(color: appStyle.colors.textPrimary),
              ),
            ),
            SettingsToggle(value: value, onChanged: onChanged ?? (_) {}),
          ],
        ),
      ),
    );
  }

  /// Every subject icon, the picked one on the button color
  Widget _iconPicker() {
    final picked = _subject.displayIcon;
    final detected = getIconType(_subject);
    return FirkaCard.single(
      height: 72,
      margin: EdgeInsets.zero,
      padding: EdgeInsets.zero,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.all(16),
        itemCount: ClassIcon.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: 16),
        itemBuilder: (context, i) {
          final icon = ClassIcon.values[i];
          return GestureDetector(
            // Picking the one the name already gives clears the override
            onTap: () => _save((o) => o.icon = icon == detected ? null : icon),
            child: Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: icon == picked
                    ? appStyle.colors.buttonSecondaryFill
                    : appStyle.colors.a15p,
              ),
              child: ClassIconWidget.icon(
                icon,
                size: 24,
                color: appStyle.colors.accent,
              ),
            ),
          );
        },
      ),
    );
  }

  /// The field starts on the current name, the user's or KRÉTA's
  Future<void> _renamePopup({
    required Object icon,
    required String title,
    required String? current,
    required String original,
    required Future<void> Function(String? value) onSave,
  }) async {
    final l10n = widget.data.l10n;
    final result = await showInputPopup(
      context,
      icon: icon,
      title: title,
      subtitle: original,
      initialValue: current ?? original,
      saveLabel: l10n.save,
      resetLabel: l10n.s_subj_reset,
      cancelLabel: l10n.cancel,
    );
    if (result == null) return;
    final value = result.value;
    // Saving the original name is the same as having no rename
    await onSave(result.reset || value == original ? null : value);
  }

  Future<void> _roundingPopup() async {
    final l10n = widget.data.l10n;
    var value = _override.rounding ?? 0.5;
    await showFirkaPopup<void>(
      context,
      icon: Majesticon.ruler2Solid,
      title: l10n.s_subj_rounding,
      subtitle: _subject.displayName,
      children: [
        StatefulBuilder(
          builder: (context, setPopupState) => Column(
            spacing: 8,
            children: [
              Text(
                value.toStringAsFixed(2),
                style: appStyle.fonts.H_H2.apply(
                  color: appStyle.colors.textPrimary,
                ),
              ),
              Slider(
                min: 0.1,
                max: 0.9,
                divisions: 80,
                value: value,
                thumbColor: appStyle.colors.accent,
                activeColor: appStyle.colors.secondary,
                inactiveColor: appStyle.colors.a15p,
                onChanged: (v) => setPopupState(() => value = v),
              ),
              popupButton(
                label: l10n.save,
                color: appStyle.colors.accent,
                onTap: () {
                  Navigator.of(context).pop();
                  _save((o) => o.rounding = value);
                },
              ),
              popupButton(
                label: l10n.s_subj_reset,
                color: appStyle.colors.buttonSecondaryFill,
                onTap: () {
                  Navigator.of(context).pop();
                  _save((o) => o.rounding = null);
                },
              ),
              popupButton(
                label: l10n.cancel,
                color: appStyle.colors.buttonSecondaryFill,
                onTap: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _sheetTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        Text(
          title,
          style: appStyle.fonts.H_18px.apply(
            color: appStyle.colors.textPrimary,
          ),
        ),
        Text(
          subtitle,
          style: appStyle.fonts.B_14R.apply(
            color: appStyle.colors.textSecondary,
          ),
        ),
      ],
    );
  }

  /// Which lessons the excusal is for: chosen weekly ones, chosen ones of
  /// the A or B week, or every lesson of the subject
  void _excusalSheet() {
    final l10n = widget.data.l10n;
    void pick(VoidCallback then) {
      Navigator.of(context).pop();
      then();
    }

    showFirkaBottomSheet(context, [
      _sheetTitle(l10n.s_subj_excuse, l10n.s_subj_excuse_desc),
      const SizedBox(height: 20),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: settingsItemGap,
        children: [
          _row(
            title: l10n.s_subj_excuse_week,
            onTap: () => pick(() => _slotsSheet(ExcusalKind.week)),
          ),
          _row(
            title: l10n.s_subj_excuse_ab,
            onTap: () => pick(() => _slotsSheet(ExcusalKind.abWeek)),
          ),
          _row(
            title: l10n.s_subj_excuse_all,
            onTap: () => pick(
              () => _save(
                (o) => o.excusal = const SubjectExcusal(ExcusalKind.subject),
              ),
            ),
          ),
        ],
      ),
      if (_override.excusal != null) ...[
        const SizedBox(height: 16),
        popupButton(
          label: l10n.s_subj_reset,
          color: appStyle.colors.buttonSecondaryFill,
          onTap: () => pick(() => _save((o) => o.excusal = null)),
        ),
      ],
    ]);
  }

  /// One switch per weekly lesson of the subject, split into the A and B
  /// week for [ExcusalKind.abWeek]. Each switch saves at once, like the
  /// settings.
  Future<void> _slotsSheet(ExcusalKind kind) async {
    // Opened right after the screen, the lessons may still be loading
    await _lessonsLoaded;
    if (!mounted) return;
    final l10n = widget.data.l10n;
    final current = _override.excusal;

    // The first lesson in each slot stands for it, in week order
    int minuteOfWeek(DateTime t) => t.weekday * 1440 + t.hour * 60 + t.minute;
    final slots = <String, LessonCacheModel>{};
    final ordered = [..._lessons]
      ..sort((a, b) => minuteOfWeek(a.start).compareTo(minuteOfWeek(b.start)));
    for (final lesson in ordered) {
      final aWeek = kind == ExcusalKind.abWeek ? lesson.start.isAWeek() : null;
      slots.putIfAbsent(SubjectExcusal.slot(lesson.start, aWeek), () => lesson);
    }
    // Switching from another kind starts from the lessons it already covers
    final picked = current?.kind == kind
        ? {...current!.slots}
        : {
            for (final e in slots.entries)
              if (current?.covers(e.value.start) ?? false) e.key,
          };

    String label(LessonCacheModel lesson) =>
        '${DateFormat.EEEE(l10n.localeName).format(lesson.start)} '
        '${lesson.start.format(l10n, FormatMode.hmm)} – '
        '${lesson.end.format(l10n, FormatMode.hmm)}';

    showFirkaBottomSheet(context, [
      _sheetTitle(
        kind == ExcusalKind.week
            ? l10n.s_subj_excuse_week
            : l10n.s_subj_excuse_ab,
        _subject.displayName,
      ),
      const SizedBox(height: 20),
      StatefulBuilder(
        builder: (context, setSheetState) {
          List<Widget> group(String prefix) => [
            for (final e in slots.entries)
              if (e.key.startsWith(prefix))
                _toggle(
                  title: label(e.value),
                  value: picked.contains(e.key),
                  onChanged: (on) async {
                    on ? picked.add(e.key) : picked.remove(e.key);
                    await _save(
                      (o) => o.excusal = picked.isEmpty
                          ? null
                          : SubjectExcusal(kind, {...picked}),
                    );
                    if (context.mounted) setSheetState(() {});
                  },
                ),
          ];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: settingsItemGap,
            children: [
              if (slots.isEmpty)
                Text(
                  l10n.s_subj_excuse_no_lessons,
                  style: appStyle.fonts.B_14R.apply(
                    color: appStyle.colors.textSecondary,
                  ),
                )
              else if (kind == ExcusalKind.week)
                ...group('')
              else ...[
                _label(l10n.s_subj_excuse_a),
                ...group('A-'),
                _label(l10n.s_subj_excuse_b),
                ...group('B-'),
              ],
            ],
          );
        },
      ),
    ]);
  }
}
