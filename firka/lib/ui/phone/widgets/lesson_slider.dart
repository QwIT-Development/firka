import 'dart:async';
import 'dart:collection';

import 'package:carousel_slider/carousel_slider.dart';
import 'package:kreta_student/consts.dart';
import 'package:firka/app/app_state.dart';
import 'package:firka_common/core/extensions.dart';
import 'package:firka/routing/chart_interaction_scope.dart';
import 'package:firka/ui/phone/widgets/home_main_new_grades.dart';
import 'package:firka/ui/phone/widgets/home_main_starting_soon.dart';
import 'package:firka/ui/phone/widgets/lesson_big.dart';
import 'package:firka_common/ui/shared/firka_icon.dart';
import 'package:firka_common/core/debug_helper.dart';
import 'package:kreta_student/data/models/grade_cache_model.dart';
import 'package:kreta_student/data/models/lesson_cache_model.dart';
import 'package:kreta_student/data/models/test_cache_model.dart';
import 'package:firka_common/ui/components/filled_circle.dart';
import 'package:firka_common/ui/components/firka_card.dart';
import 'package:firka_common/ui/theme/style.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter/rendering.dart';
import 'package:majesticons_flutter/majesticons_flutter.dart';

class _LessonSliderState extends State<LessonSlider> {
  DateTime now = timeNow();
  int? swipeBack;
  late Timer timer;
  int? activeLessonIndex;

  int? centeredPageIndex;
  CarouselSliderController controller = CarouselSliderController();

  @override
  void initState() {
    super.initState();

    timer = Timer.periodic(Duration(seconds: 1), (timer) async {
      if (widget.lessons.isEmpty || !mounted) return;
      setState(() {
        if (swipeBack != null) swipeBack = swipeBack! - 1;
        now = timeNow();
      });
    });
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style ?? appStyle;
    final lessons = widget.lessons;
    final hasNewGrades = widget.newGrades.isNotEmpty;

    if (!hasNewGrades && lessons.isEmpty) {
      return SizedBox();
    }

    // The sun card only greets the day before its first lesson and the moon
    // card only closes it after the last one, in between it is the lessons
    final before = lessons.isNotEmpty && now.isBefore(lessons.first.start);
    final after = lessons.isEmpty || !now.isBefore(lessons.last.end);
    final currentLesson = before || after
        ? null
        : lessons.firstWhereOrNull((l) => now.isBefore(l.end));

    final pages = <Widget>[];
    final dots = <Widget Function(bool centered)>[];
    void add(Widget page, Widget Function(bool centered) dot) {
      pages.add(
        Padding(padding: EdgeInsets.symmetric(horizontal: 5), child: page),
      );
      dots.add(dot);
    }

    Widget Function(bool) icon(FirkaIconType type, Object data) =>
        (centered) => FirkaIconWidget(
          type,
          data,
          color: centered
              ? style.colors.accent
              : style.colors.accent.withAlpha(128),
          size: centered ? 16 : 12,
        );
    Widget Function(bool) circle({bool faint = false}) =>
        (centered) => FilledCircle(
          diameter: centered ? 10 : 8,
          color: faint
              ? style.colors.accent.withAlpha(128)
              : style.colors.accent,
          child: SizedBox(),
        );
    Widget Function(bool) cardDot() =>
        (centered) => SvgPicture.asset(
          newGradesCardIcon,
          width: centered ? 16 : 12,
          height: centered ? 16 : 12,
          color: centered
              ? style.colors.accent
              : style.colors.accent.withAlpha(128),
        );
    final newGrades = NewGradesWidget(
      style: widget.style,
      initData.l10n,
      widget.newGrades,
      onTap: widget.onNewGradesTap,
    );

    int focus = 0;
    if (after) {
      if (lessons.isNotEmpty) {
        add(
          _summaryCard(style),
          icon(FirkaIconType.majesticons, Majesticon.moonSolid),
        );
      }
      if (hasNewGrades) add(newGrades, cardDot());
      if (lessons.isNotEmpty) {
        for (final test in widget.tomorrowTests) {
          add(
            LessonBigWidget(
              initData,
              test.lesson.value!,
              tomorrow: true,
              style: widget.style,
            ),
            circle(faint: true),
          );
        }
      }
    } else {
      if (before) {
        add(
          StartingSoonWidget(initData.l10n, now, lessons, style: widget.style),
          icon(FirkaIconType.majesticonsLocal, "sunSolid"),
        );
      }
      for (final lesson in lessons) {
        // Grades that came in during the day wait just before the lesson
        // that is on now
        if (hasNewGrades && lesson == currentLesson) {
          add(newGrades, cardDot());
        }
        if (lesson == currentLesson) focus = pages.length;
        add(
          LessonBigWidget(
            initData,
            lesson,
            active: lesson == currentLesson,
            last: lesson == lessons.last,
            style: widget.style,
          ),
          circle(),
        );
      }
    }

    // A new phase or a new lesson brings the carousel back to it
    final phase = Object.hash(before, after, currentLesson, pages.length);
    if (activeLessonIndex != phase) {
      activeLessonIndex = phase;
      centeredPageIndex = focus;
      if (controller.ready) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && controller.ready) controller.animateToPage(focus);
        });
      }
    } else if (controller.ready &&
        swipeBack == 0 &&
        centeredPageIndex != focus) {
      swipeBack = null;
      controller.animateToPage(focus);
    }

    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      spacing: 12,
      children: [
        OverflowBox(
          maxWidth: MediaQuery.widthOf(context),
          fit: OverflowBoxFit.deferToChild,
          child: Listener(
            behavior: HitTestBehavior.deferToChild,
            onPointerDown: (_) =>
                ChartInteractionScope.of(context).value = true,
            onPointerUp: (_) => ChartInteractionScope.of(context).value = false,
            onPointerCancel: (_) =>
                ChartInteractionScope.of(context).value = false,
            child: CarouselSlider(
              items: pages,
              carouselController: controller,
              options: CarouselOptions(
                initialPage: focus,
                height: 104,
                viewportFraction: 346 / 376,
                enableInfiniteScroll: false,
                onPageChanged: (index, reason) {
                  centeredPageIndex = index;
                  // Swiped away, it comes back to the current card in 5s
                  swipeBack = index == focus
                      ? null
                      : reason == CarouselPageChangedReason.manual
                      ? 5
                      : swipeBack;
                  setState(() {});
                },
              ),
            ),
          ),
        ),
        SizedBox(
          height: 16,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 8,
            children: [
              for (final (i, dot) in dots.indexed) dot(centeredPageIndex == i),
            ],
          ),
        ),
      ],
    );
  }

  /// The evening card: rest, and how many tests tomorrow brings.
  Widget _summaryCard(FirkaStyle style) {
    final tests = widget.tomorrowTests;
    return FirkaCard.single(
      style: widget.style,
      padding: EdgeInsets.all(16),
      margin: EdgeInsets.only(bottom: 1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              FilledCircle(
                diameter: 32,
                color: style.colors.a15p,
                child: FirkaIconWidget(
                  FirkaIconType.majesticons,
                  Majesticon.moonSolid,
                  size: 20,
                  color: style.colors.accent,
                ),
              ),
              SizedBox(width: 8),
              Text(
                tests.isEmpty
                    ? initData.l10n.tt_no_classes_l2
                    : initData.l10n.get_ready,
                style: style.fonts.B_16SB.apply(
                  color: style.colors.textPrimary,
                ),
              ),
            ],
          ),
          Container(
            height: 28,
            padding: EdgeInsets.symmetric(horizontal: 6),
            decoration: ShapeDecoration(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              color: style.colors.background,
            ),
            child: Row(
              children: [
                FirkaIconWidget(
                  FirkaIconType.majesticons,
                  Majesticon.editPen4Solid,
                  size: 12,
                  color: style.colors.accent,
                ),
                SizedBox(width: 8),
                Text(
                  tests.isEmpty
                      ? initData.l10n.no_tests_tomorrow
                      : initData.l10n.tests_tomorrow(tests.length.toString()),
                  style: style.fonts.B_16R.apply(
                    color: style.colors.textPrimary,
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

class LessonSlider extends StatefulWidget {
  final List<LessonCacheModel> lessons;

  /// Tomorrow's tests, each with its lesson
  final List<TestCacheModel> tomorrowTests;
  final List<GradeCacheModel> newGrades;
  final VoidCallback? onNewGradesTap;

  /// Renders from this style instead of the global one, so a preview can
  /// show a theme the user has not applied.
  final FirkaStyle? style;

  LessonSlider(
    Iterable<LessonCacheModel> lessons,
    this.tomorrowTests, {
    this.newGrades = const [],
    this.onNewGradesTap,
    this.style,
    super.key,
  }) : lessons = lessons
           .where(((l) => l.type != TimetableConsts.event))
           .toList();

  @override
  State<StatefulWidget> createState() => _LessonSliderState();
}
