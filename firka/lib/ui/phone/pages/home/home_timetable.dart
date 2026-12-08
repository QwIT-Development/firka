import 'dart:async';

import 'package:firka/core/news.dart';
import 'package:firka_common/ui/shared/back_header.dart';
import 'package:firka/ui/phone/widgets/tt_header.dart';
import 'package:firka/ui/phone/widgets/tt_add_sheet.dart';
import 'package:firka/core/day_notes.dart';
import 'package:firka/ui/phone/widgets/bottom_tt_icon.dart';
import 'package:firka/ui/phone/widgets/tt_day.dart';
import 'package:kreta_student/data/models/lesson_cache_model.dart';
import 'package:kreta_student/data/util.dart';
import 'package:isar_community/isar.dart';
import 'package:firka_common/core/debug_helper.dart';
import 'package:firka_common/core/extensions.dart';
import 'package:firka/core/settings.dart';
import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/core/settings/settings_schema.dart';
import 'package:firka_common/ui/theme/style.dart';
import 'package:firka_common/ui/components/firka_icon_button.dart';
import 'package:firka/ui/phone/screens/settings/settings_screen.dart';
import 'package:firka/ui/phone/widgets/bubble_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart';
import 'package:majesticons_flutter/majesticons_flutter.dart';

import 'package:kreta_student/consts.dart';
import 'package:firka_common/core/state/firka_state.dart';
import 'package:firka/app/app_state.dart';
import 'package:firka/core/bloc/home_refresh_cubit.dart';
import 'package:firka_common/core/bloc/settings_cubit.dart';
import 'package:firka_common/ui/shared/firka_icon.dart';

class HomeTimetableScreen extends StatefulWidget {
  final AppInitialization data;

  /// Opened from "Több" over the whole screen, with a back header
  final bool pushed;

  const HomeTimetableScreen(this.data, {this.pushed = false, super.key});

  @override
  State<HomeTimetableScreen> createState() => _HomeTimetableScreen();
}

class _HomeTimetableScreen extends FirkaState<HomeTimetableScreen>
    with TickerProviderStateMixin {
  static const int _originIndex = 100000;

  final Map<DateTime, List<LessonCacheModel>> _lessonsCache = {};
  final Map<int, DateTime> _indexToDate = {};

  final PageController _pageController = PageController(
    initialPage: _originIndex,
  );
  final GlobalKey _pageViewKey = GlobalKey();

  int _activePageIndex = _originIndex;
  late DateTime _currentTabWeekMonday;
  late List<DateTime> _tabDays;

  bool animating = false;
  int? _programmaticTargetIndex;

  late final AnimationController _weekSlideController;
  Widget? _outgoingWeek;
  int _weekSlideDir = 0;

  _HomeTimetableScreen();

  void _onNotesChanged() => setState(() {});

  @override
  void initState() {
    super.initState();
    dayNotes.addListener(_onNotesChanged);

    _weekSlideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
      value: 1,
    );

    var today = timeNow().getMidnight();
    var anchor = today;
    while (!_isDayVisible(anchor)) {
      anchor = anchor.add(Duration(days: 1));
    }
    _indexToDate[_originIndex] = anchor;

    _currentTabWeekMonday = _activeWeekMonday;
    _tabDays = _visibleDaysOfWeek(_currentTabWeekMonday);
  }

  @override
  void dispose() {
    dayNotes.removeListener(_onNotesChanged);
    _weekSlideController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  DateTime get _activeDay => _dateForIndex(_activePageIndex);

  DateTime get _activeWeekMonday => _activeDay.getMonday().getMidnight();

  List<LessonCacheModel> _lessonsFor(DateTime day) {
    return _lessonsCache.putIfAbsent(
      day,
      () => widget.data.client!.cache
          .getTimeTable()
          .on(day)
          .sortByStart()
          .findAllSync(),
    );
  }

  bool _isDayVisible(DateTime day) {
    if (day.weekday <= 5) return true;
    return _lessonsFor(day).any((l) => l.type != TimetableConsts.event);
  }

  List<DateTime> _visibleDaysOfWeek(DateTime monday) {
    return [
      for (int i = 0; i < 7; i++)
        if (_isDayVisible(monday.add(Duration(days: i))))
          monday.add(Duration(days: i)),
    ];
  }

  DateTime _dateForIndex(int index) {
    final cached = _indexToDate[index];
    if (cached != null) return cached;

    var nearest = _indexToDate.keys.reduce(
      (a, b) => (a - index).abs() < (b - index).abs() ? a : b,
    );
    var date = _indexToDate[nearest]!;
    final dir = index > nearest ? 1 : -1;
    var i = nearest;
    while (i != index) {
      date = date.add(Duration(days: dir));
      if (_isDayVisible(date)) i += dir;
    }

    _indexToDate[index] = date;
    return date;
  }

  int _indexForDate(DateTime day) {
    day = day.getMidnight();

    var nearest = _indexToDate.entries.reduce(
      (a, b) =>
          (a.value.difference(day)).abs() < (b.value.difference(day)).abs()
          ? a
          : b,
    );
    var index = nearest.key;
    var date = nearest.value;
    final dir = day.isAfter(date) ? 1 : -1;
    while (!date.isAtSameMomentAs(day)) {
      date = date.add(Duration(days: dir));
      if (_isDayVisible(date)) index += dir;
    }

    _indexToDate[index] = date;
    return index;
  }

  Widget _dayPageFor(DateTime day) {
    bool isEvent(LessonCacheModel model) {
      return model.type == TimetableConsts.event;
    }

    final lessons = List<LessonCacheModel>.from(_lessonsFor(day))
      ..removeWhere(isEvent);
    final events = List<LessonCacheModel>.from(_lessonsFor(day))
      ..retainWhere(isEvent);
    return TimeTableDayWidget(
      lessons,
      events,
      day: day,
      notes: notesOn(day),
      onRefresh: () async {
        unawaited(showNewNews());
        await widget.data.client!.pullRefresh(
          () => widget.data.client!.getLessonsCovering(
            _currentTabWeekMonday,
            _currentTabWeekMonday.add(const Duration(days: 7)),
          ),
        );
        _lessonsCache.clear();
        if (mounted) setState(() {});
      },
    );
  }

  Widget _weekTabBar(List<DateTime> days, DateTime activeDay) {
    final tabs = <Widget>[];
    for (final day in days) {
      Widget ttWidget = BottomTimeTableNavIconWidget(
        widget.data.l10n,
        () {
          _goToDay(day);
        },
        day.isAtSameMomentAs(activeDay),
        day,
      );

      if (_lessonsFor(day).any((l) => l.test.loadAndGet() != null)) {
        tabs.add(
          Stack(
            children: [
              ttWidget,
              Transform.translate(offset: Offset(34, -9), child: BubbleTest()),
            ],
          ),
        );
      } else {
        tabs.add(ttWidget);
      }
    }

    return Container(
      padding: EdgeInsets.only(bottom: 2),
      decoration: ShapeDecoration(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(0)),
        shadows: [
          BoxShadow(
            color: appStyle.colors.background,
            blurRadius: 36,
            offset: Offset(0, -27),
          ),
        ],
      ),
      child: Center(child: Wrap(spacing: 16, children: tabs)),
    );
  }

  Widget _weekPanel({
    required Widget dayChild,
    required List<DateTime> tabDays,
    required DateTime activeDay,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: dayChild),
        _weekTabBar(tabDays, activeDay),
      ],
    );
  }

  void _shiftWeek(int weeks) {
    final targetMonday = _currentTabWeekMonday.add(Duration(days: 7 * weeks));
    final offset = _activeDay.difference(_currentTabWeekMonday).inDays;
    var target = targetMonday.add(Duration(days: offset));
    if (!_isDayVisible(target)) {
      target = _visibleDaysOfWeek(targetMonday).first;
    }
    _goToDay(target, animate: false);
  }

  void _goToDay(DateTime day, {bool animate = true}) async {
    if (animating) return;

    final targetIndex = _indexForDate(day);
    if (targetIndex == _activePageIndex) return;

    HapticFeedback.mediumImpact();
    _programmaticTargetIndex = targetIndex;

    final weekChanged = !day.getMonday().getMidnight().isAtSameMomentAs(
      _currentTabWeekMonday,
    );

    if (!animate) {
      if (weekChanged) {
        await _slideToWeek(targetIndex, day);
      } else {
        animating = true;
        _pageController.jumpToPage(targetIndex);
        animating = false;
      }
      return;
    }

    animating = true;
    try {
      await _pageController.animateToPage(
        targetIndex,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } finally {
      animating = false;
    }
  }

  Future<void> _slideToWeek(int targetIndex, DateTime day) async {
    _visibleDaysOfWeek(day.getMonday().getMidnight());

    _outgoingWeek = _weekPanel(
      dayChild: _dayPageFor(_activeDay),
      tabDays: List<DateTime>.from(_tabDays),
      activeDay: _activeDay,
    );
    _weekSlideDir = targetIndex > _activePageIndex ? 1 : -1;
    _weekSlideController.value = 0;

    animating = true;
    _pageController.jumpToPage(targetIndex);
    if (mounted) setState(() {});

    try {
      await _weekSlideController.forward();
    } finally {
      if (mounted) {
        _outgoingWeek = null;
        animating = false;
        setState(() {});
      } else {
        animating = false;
      }
    }
  }

  void _onPageChanged(int index) {
    if (!mounted) return;

    final programmatic = _programmaticTargetIndex != null;
    if (programmatic && (index == _programmaticTargetIndex || !animating)) {
      _programmaticTargetIndex = null;
    }
    if (!programmatic) {
      HapticFeedback.mediumImpact();
    }

    setState(() {
      _activePageIndex = index;
      final weekMonday = _activeWeekMonday;
      if (!weekMonday.isAtSameMomentAs(_currentTabWeekMonday)) {
        _currentTabWeekMonday = weekMonday;
        _tabDays = _visibleDaysOfWeek(weekMonday);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<SettingsCubit, SettingsState>(
      listener: (context, state) {
        if (mounted) setState(() {});
      },
      child: BlocListener<HomeRefreshCubit, HomeRefreshState>(
        listenWhen: (previous, current) =>
            current.refreshTrigger != previous.refreshTrigger,
        listener: (context, state) {
          // Underlying writes are correct now (see kreta_client.dart), so
          // a plain clear()+reread is reliable and needs no stale-value
          // workaround.
          _lessonsCache.clear();
          setState(() {});
        },
        child: _buildContent(context),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    final showABTimetable = Settings.ttToastABTimetable.value;

    return Stack(
      children: [
        Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ClipRect(
                child: AnimatedBuilder(
                  animation: _weekSlideController,
                  builder: (context, child) {
                    final sliding = _outgoingWeek != null;
                    final t = sliding
                        ? Curves.easeInOut.transform(_weekSlideController.value)
                        : 1.0;
                    final dx = _weekSlideDir * MediaQuery.sizeOf(context).width;
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        Transform.translate(
                          offset: Offset((1 - t) * dx, 0),
                          child: IgnorePointer(ignoring: sliding, child: child),
                        ),
                        if (_outgoingWeek != null)
                          IgnorePointer(
                            child: Transform.translate(
                              offset: Offset(-t * dx, 0),
                              child: _outgoingWeek,
                            ),
                          ),
                      ],
                    );
                  },
                  child: _weekPanel(
                    dayChild: PageView.builder(
                      key: _pageViewKey,
                      controller: _pageController,
                      onPageChanged: _onPageChanged,
                      itemBuilder: (context, index) {
                        return _dayPageFor(_dateForIndex(index));
                      },
                    ),
                    tabDays: _tabDays,
                    activeDay: _activeDay,
                  ),
                ),
              ),
            ),
          ],
        ),
        Column(
          children: [
            SizedBox(
              width: MediaQuery.of(context).size.width,
              height: 20 + 74 + 16 + ttHeaderExtra,
              child: Padding(
                // The 32px buttons centre the title 4px lower than on the other
                // tabs, so the top inset is 4px less than their 24
                padding: EdgeInsets.fromLTRB(20, ttHeaderTop, 20, 0),
                child: Column(
                  children: [
                    TtHeaderRow(
                      children: [
                        if (widget.pushed)
                          BackHeader(widget.data.l10n.timetable)
                        else
                          Text(
                            headingText(widget.data.l10n.timetable),
                            style: appStyle.fonts.H_H2.apply(
                              color: appStyle.colors.textPrimary,
                            ),
                          ),
                        Row(
                          spacing: 8,
                          children: [
                            FirkaIconButton(
                              onTap: () {
                                context.push('/timetable/monthly');
                              },
                              child: FirkaIconWidget(
                                FirkaIconType.majesticons,
                                Majesticon.tableSolid,
                                size: 20.0,
                                color: appStyle.colors.accent,
                              ),
                            ),
                            FirkaIconButton(
                              onTap: () {
                                final day = _activeDay;
                                showAddToTimetableSheet(
                                  context,
                                  widget.data,
                                  day,
                                  _lessonsFor(day)
                                      .where(
                                        (l) => l.type != TimetableConsts.event,
                                      )
                                      .toList(),
                                );
                              },
                              child: FirkaIconWidget(
                                FirkaIconType.majesticons,
                                Majesticon.plusLine,
                                size: 20.0,
                                color: appStyle.colors.accent,
                              ),
                            ),
                            FirkaIconButton(
                              onTap: () {
                                showSettingsSheet(
                                  context,
                                  MediaQuery.of(context).size.height * 0.4,
                                  widget.data,
                                  timetableToastTree(widget.data.l10n),
                                );
                              },
                              child: FirkaIconWidget(
                                FirkaIconType.majesticons,
                                Majesticon.settingsCogSolid,
                                size: 20.0,
                                color: appStyle.colors.accent,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: FirkaIconWidget(
                              FirkaIconType.icons,
                              "dropdownLeft",
                              size: 24,
                              color: appStyle.colors.accent,
                            ),
                          ),
                          onTap: () {
                            _shiftWeek(-1);
                          },
                        ),
                        GestureDetector(
                          child: Row(
                            spacing: 4,
                            children: [
                              Text(
                                _currentTabWeekMonday.format(
                                  widget.data.l10n,
                                  FormatMode.yyyymmddwedd,
                                ),
                                style: appStyle.fonts.B_16R.apply(
                                  color: appStyle.colors.textPrimary,
                                ),
                              ),
                              if (showABTimetable) ...[
                                Text(
                                  "•",
                                  style: appStyle.fonts.B_16R.apply(
                                    color: appStyle.colors.accent,
                                  ),
                                ),
                                Text(
                                  _currentTabWeekMonday.isAWeek()
                                      ? widget.data.l10n.a_week
                                      : widget.data.l10n.b_week,
                                  style: appStyle.fonts.B_16R.apply(
                                    color: appStyle.colors.textPrimary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          onTap: () {
                            var today = timeNow().getMidnight();
                            while (!_isDayVisible(today)) {
                              today = today.add(Duration(days: 1));
                            }
                            _goToDay(today, animate: false);
                          },
                        ),
                        GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: FirkaIconWidget(
                              FirkaIconType.icons,
                              "dropdownRight",
                              size: 24,
                              color: appStyle.colors.accent,
                            ),
                          ),
                          onTap: () {
                            _shiftWeek(1);
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
