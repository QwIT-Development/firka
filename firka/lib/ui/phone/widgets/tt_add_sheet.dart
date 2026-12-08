import 'dart:math';

import 'package:firka/app/app_state.dart';
import 'package:firka/core/day_notes.dart';
import 'package:firka_common/core/extensions.dart';
import 'package:firka/ui/components/firka_popup.dart';
import 'package:firka/ui/phone/pages/extras/firka_toast.dart';
import 'package:firka_student_common/ui/shared/class_icon.dart';
import 'package:firka_common/ui/shared/firka_icon.dart';
import 'package:firka_common/ui/theme/style.dart';
import 'package:firka_student_common/core/subject_overrides.dart';
import 'package:kreta_student/data/models/lesson_cache_model.dart';
import 'package:flutter/material.dart';
import 'package:majesticons_flutter/majesticons_flutter.dart';

/// "Hozzáadás az órarendedhez": a note for [day], or a test in one of its
/// [lessons].
Future<void> showAddToTimetableSheet(
  BuildContext context,
  AppInitialization data,
  DateTime day,
  List<LessonCacheModel> lessons,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: appStyle.colors.a15p,
    builder: (context) => Padding(
      // The text field stays above the keyboard
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: _AddSheet(data: data, day: day, lessons: lessons),
    ),
  );
}

class _AddSheet extends StatefulWidget {
  final AppInitialization data;
  final DateTime day;
  final List<LessonCacheModel> lessons;

  const _AddSheet({
    required this.data,
    required this.day,
    required this.lessons,
  });

  @override
  State<_AddSheet> createState() => _AddSheetState();
}

class _AddSheetState extends State<_AddSheet> {
  final _text = TextEditingController();
  var _test = false;

  /// A test asks which lesson it is in once its topic is written
  var _pickingLesson = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    final text = _text.text.trim();
    final l10n = widget.data.l10n;
    if (text.isEmpty) return;
    if (!_test) {
      await addDayNote(widget.day, DayNote.note(text));
      if (mounted) Navigator.of(context).pop();
      return;
    }
    if (widget.lessons.isEmpty) {
      showInfoToast(context, l10n.tt_add_no_lessons);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _pickingLesson = true);
  }

  Future<void> _pick(LessonCacheModel lesson) async {
    await addDayNote(
      widget.day,
      DayNote.test(
        _text.text.trim(),
        subject: lesson.subject.value?.displayName.firstUpper(),
        lessonNth: lesson.dailyNth,
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.data.l10n;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        20,
        18,
        20,
        max(40, MediaQuery.viewPaddingOf(context).bottom + 20),
      ),
      decoration: BoxDecoration(
        color: appStyle.colors.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: appStyle.colors.shadowColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            _pickingLesson ? l10n.tt_add_pick_lesson : l10n.tt_add_title,
            style: appStyle.fonts.H_16px.apply(
              color: appStyle.colors.textPrimary,
            ),
          ),
          const SizedBox(height: 20),
          if (_pickingLesson)
            ..._lessonChoices()
          else ...[
            _kindSwitch(l10n.tt_add_note, l10n.tt_add_test),
            const SizedBox(height: 10),
            _input(_test ? l10n.tt_add_test_hint : l10n.tt_add_note_hint),
          ],
          const SizedBox(height: 20),
          Row(
            children: [
              pillButton(
                l10n.cancel,
                primary: false,
                onTap: () => Navigator.of(context).pop(),
              ),
              const Spacer(),
              if (!_pickingLesson)
                pillButton(
                  l10n.tt_add_continue,
                  primary: true,
                  onTap: _continue,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _kindSwitch(String note, String test) {
    Widget half(String label, bool selected, VoidCallback onTap) => Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? appStyle.colors.buttonSecondaryFill
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            style: selected
                ? appStyle.fonts.B_16SB.apply(
                    color: appStyle.colors.textPrimary,
                  )
                : appStyle.fonts.B_16R.apply(
                    color: appStyle.colors.textSecondary,
                  ),
          ),
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: appStyle.colors.card,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        spacing: 4,
        children: [
          half(note, !_test, () => setState(() => _test = false)),
          half(test, _test, () => setState(() => _test = true)),
        ],
      ),
    );
  }

  Widget _input(String hint) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: appStyle.colors.card,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        spacing: 8,
        children: [
          FirkaIconWidget(
            FirkaIconType.majesticons,
            _test ? Majesticon.editPen4Solid : Majesticon.noteTextSolid,
            size: 24,
            color: appStyle.colors.accent,
          ),
          Expanded(
            child: TextField(
              controller: _text,
              autofocus: true,
              maxLength: 120,
              cursorColor: appStyle.colors.accent,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _continue(),
              style: appStyle.fonts.B_16R.apply(
                color: appStyle.colors.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: appStyle.fonts.B_16R.apply(
                  color: appStyle.colors.textTertiary,
                ),
                counterText: '',
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _lessonChoices() {
    return [
      for (final lesson in widget.lessons)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: GestureDetector(
            onTap: () => _pick(lesson),
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: appStyle.colors.card,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                spacing: 8,
                children: [
                  Text(
                    lesson.dailyNth.toString(),
                    style: appStyle.fonts.B_14SB.apply(
                      color: appStyle.colors.accent,
                    ),
                  ),
                  ClassIconWidget(
                    subject: lesson.subject.value!,
                    color: appStyle.colors.accent,
                    size: 20,
                  ),
                  Expanded(
                    child: Text(
                      lesson.subject.value!.displayName.firstUpper(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: appStyle.fonts.B_16SB.apply(
                        color: appStyle.colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
    ];
  }
}
