import 'dart:async';
import 'package:firka_student_common/core/lesson_sync.dart';
import 'dart:convert';
import 'dart:math';

import 'package:kreta_student/data/models/grade_cache_model.dart';
import 'package:kreta_student/data/models/lesson_cache_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_arc_text/flutter_arc_text.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:watch_connectivity/watch_connectivity.dart';
import 'package:wearable_rotary/wearable_rotary.dart';
import 'package:wear_plus/wear_plus.dart';

import 'package:firka_wear/app/app_state.dart';
import 'package:firka_wear/core/bloc/wear_sync_cubit.dart';
import 'package:firka_common/core/debug_helper.dart';
import 'package:firka_student_common/core/icon_helper.dart';
import 'package:firka_wear/core/extensions.dart';
import 'package:firka_common/core/extensions.dart';
import 'package:firka_common/l10n/app_localizations.dart';
import 'package:firka_student_common/ui/components/grade.dart';
import 'package:firka_student_common/ui/shared/class_icon.dart';
import 'package:firka_common/ui/theme/style.dart';
import 'package:firka_wear/ui/wear/widgets/circular_progress_indicator.dart';

part 'home_screen_body.dart';

const _listPadding = 16.0;

class WearHomeScreen extends StatefulWidget {
  final WearAppInitialization data;

  const WearHomeScreen(this.data, {super.key});

  @override
  State<WearHomeScreen> createState() => _WearHomeScreenState();
}

class _WearHomeScreenState extends State<WearHomeScreen> {
  WearAppInitialization get data => widget.data;

  List<LessonCacheModel> today = List.empty(growable: true);
  DateTime now = timeNow();
  Timer? timer;
  bool init = false;
  final platform = MethodChannel('firka.app/main');
  final watch = WatchConnectivity();
  final _scrollController = ScrollController();
  StreamSubscription<RotaryEvent>? _rotarySub;

  /// One key per lesson, card or hero, in list order, to find where each sits.
  final _snapKeys = <GlobalKey>[];

  /// Crown rotation collected towards the next step.
  double _rotaryDelta = 0;

  /// Where the running snap animation ends, so fast crown turns keep stepping.
  double? _snapTarget;
  StreamSubscription? _messageSub;
  WearSyncCubit? _syncCubit;

  bool disposed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncCubit ??= context.read<WearSyncCubit>();
  }

  @override
  void initState() {
    super.initState();
    now = timeNow();
    today = data.syncStore.getLessonsForDate(now);
    init = data.syncStore.timetable.isNotEmpty;
    _messageSub = watch.messageStream.listen((e) {
      final raw = Map<String, dynamic>.from(e);
      final data = raw['data'];
      final msg = data is String
          ? jsonDecode(data) as Map<String, dynamic>
          : raw;
      if (msg['id'] == 'sync_data') _onSyncData(msg);
    });
    timer = Timer.periodic(Duration(seconds: 1), (timer) async {
      setState(() {
        now = timeNow();
      });
    });
    _rotarySub = rotaryEvents.listen(_onRotaryEvent);
    initStateAsync();
  }

  static const _rotaryStep = 40.0;

  void _onRotaryEvent(RotaryEvent event) {
    if (!_scrollController.hasClients) return;
    final sign = event.direction == RotaryDirection.clockwise ? 1 : -1;
    if (_rotaryDelta.sign == -sign) _rotaryDelta = 0;
    final magnitude = event.magnitude ?? 0;
    // A missing or zero magnitude (Tizen, adb input) counts as a full step.
    _rotaryDelta += sign * (magnitude > 0 ? magnitude : _rotaryStep);
    if (_rotaryDelta.abs() < _rotaryStep) return;
    _rotaryDelta = 0;

    final from = _snapTarget ?? _scrollController.offset;
    final offsets = _snapOffsets();
    final ahead = sign > 0
        ? offsets.where((o) => o > from + 1)
        : offsets.where((o) => o < from - 1);
    if (ahead.isEmpty) return;
    _snapTo(sign > 0 ? ahead.reduce(min) : ahead.reduce(max));
  }

  /// Scroll offsets that bring each lesson or card to the middle of the screen.
  List<double> _snapOffsets() {
    final position = _scrollController.position;
    final offsets = <double>[];
    for (final key in _snapKeys) {
      final box = key.currentContext?.findRenderObject();
      if (box == null || !box.attached) continue;
      final offset = RenderAbstractViewport.of(
        box,
      ).getOffsetToReveal(box, 0.5).offset;
      offsets.add(
        offset.clamp(position.minScrollExtent, position.maxScrollExtent),
      );
    }
    return offsets;
  }

  void _snapToNearest() {
    if (!_scrollController.hasClients || _snapTarget != null) return;
    final offsets = _snapOffsets();
    if (offsets.isEmpty) return;
    final current = _scrollController.offset;
    final nearest = offsets.reduce(
      (a, b) => (a - current).abs() <= (b - current).abs() ? a : b,
    );
    if ((nearest - current).abs() > 1) _snapTo(nearest);
  }

  Future<void> _snapTo(double offset) async {
    HapticFeedback.lightImpact();
    _snapTarget = offset;
    await _scrollController.animateTo(
      offset,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
    );
    if (_snapTarget == offset) _snapTarget = null;
  }

  GlobalKey _snapKey(int i) {
    while (_snapKeys.length <= i) {
      _snapKeys.add(GlobalKey());
    }
    return _snapKeys[i];
  }

  void _onSyncData(Map<String, dynamic> msg) async {
    if (disposed) return;
    _syncCubit?.setSyncing(true);
    try {
      final lastSyncAt = msg['lastSyncAt'] != null
          ? DateTime.parse(msg['lastSyncAt'] as String)
          : null;
      final rawTimetable = msg['timetable'] as List<dynamic>? ?? [];
      final timetable = rawTimetable
          .map((e) => lessonFromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      final rawGrades = msg['grades'] as List<dynamic>? ?? [];
      final grades = rawGrades
          .map(
            (e) =>
                GradeCacheModel.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList();
      await data.syncStore.save(
        lastSyncAt: lastSyncAt,
        timetable: timetable,
        grades: grades,
        surpriseGrades: msg['surpriseGrades'] as int? ?? 0,
      );
      watch.sendMessage(<String, dynamic>{
        'data': jsonEncode(<String, dynamic>{'id': 'sync_done'}),
      });
      if (disposed) return;
      setState(() {
        now = timeNow();
        today = data.syncStore.getLessonsForDate(now);
      });
    } finally {
      if (!disposed) _syncCubit?.setSyncing(false);
    }
  }

  Future<void> initStateAsync() async {
    now = timeNow();
    if (data.syncStore.needsSync) {
      watch.sendMessage(<String, dynamic>{
        'data': jsonEncode(<String, dynamic>{'id': 'request_sync'}),
      });
    }
    await data.syncStore.load();
    if (disposed) return;
    setState(() {
      now = timeNow();
      today = data.syncStore.getLessonsForDate(now);
      init = true;
    });
  }

  /// Tests in the synced timetable from today through the next 7 days.
  List<LessonCacheModel> _upcomingTests() {
    final from = DateTime(now.year, now.month, now.day);
    final to = from.add(const Duration(days: 7));
    return data.syncStore.timetable
        .where(
          (l) =>
              l.test.value != null &&
              !l.start.isBefore(from) &&
              l.start.isBefore(to),
        )
        .toList()
      ..sort((a, b) => a.start.compareTo(b.start));
  }

  /// Up to 5 grades from the last 7 days, newest first.
  List<GradeCacheModel> _newGrades() {
    final from = now.subtract(const Duration(days: 7));
    return (data.syncStore.grades
            .where((g) => g.writtenAt.isAfter(from))
            .toList()
          ..sort((a, b) => b.writtenAt.compareTo(a.writtenAt)))
        .take(5)
        .toList();
  }

  List<Widget> _upcomingDays(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    return [
      for (final MapEntry(key: day, value: lessons)
          in data.syncStore.timetable.upcomingDays(now).entries)
        _DayCard(
          title: DateFormat.EEEE(locale).format(day).firstUpper(),
          lessons: lessons,
        ),
    ];
  }

  /// The first screen of the list on a school day, and the ring progress
  /// while a lesson or a break is running.
  (Widget, double?) buildSchoolDayHero(BuildContext context, double height) {
    final l10n = AppLocalizations.of(context)!;

    if (!now.isAfter(today.first.start)) {
      platform.invokeMethod('activity_update');
      final untilFirst = today.first.start.difference(now);
      return (
        _HeroMessage(l10n.firstIn(untilFirst.formatDuration()), height),
        null,
      );
    }
    if (!now.isBefore(today.last.end)) {
      platform.invokeMethod('activity_cancel');
      return (_HeroMessage(l10n.noMoreClasses, height), null);
    }

    platform.invokeMethod('activity_update');
    final current = today.getCurrentLesson(now);
    final next = today.getNextLesson(now);

    if (current != null) {
      final progress =
          now.difference(current.start).inMilliseconds /
          current.end.difference(current.start).inMilliseconds;
      return (
        _LessonHero(
          height: height,
          title: l10n.wearTitle(today.getLessonNo(current)),
          lesson: current,
          heading: '${current.name}, ${current.roomName}',
          timeLeft: l10n.timeLeft(current.end.difference(now).inMinutes + 1),
          next: next,
        ),
        progress,
      );
    }

    // Between the first lesson's start and the last one's end with no lesson
    // running, so a lesson has ended and another one is still to start.
    final prev = today.getPrevLesson(now)!;
    final gap = next!.start.difference(prev.end).inMilliseconds;
    final progress = gap > 0
        ? now.difference(prev.end).inMilliseconds / gap
        : 0.0;
    return (
      _LessonHero(
        height: height,
        heading: l10n.breakTxt,
        timeLeft: l10n.timeLeft(next.start.difference(now).inMinutes + 1),
        next: next,
      ),
      progress,
    );
  }

  /// Index of the hero among the snap targets: the past lessons are above it.
  int _heroIndex = 0;

  double? _heroOffset;

  /// Opens the list on the hero, and keeps the view on the same content when
  /// lessons ending above it change the hero's position.
  void _anchorHero() {
    if (!mounted || !_scrollController.hasClients) return;
    final offsets = _snapOffsets();
    if (_heroIndex >= offsets.length) return;
    final target = offsets[_heroIndex];
    final previous = _heroOffset;
    _heroOffset = target;
    if (previous == null) {
      _scrollController.jumpTo(target);
      setState(() {});
    } else if ((target - previous).abs() > 1) {
      final position = _scrollController.position;
      _scrollController.jumpTo(
        (_scrollController.offset + target - previous).clamp(
          position.minScrollExtent,
          position.maxScrollExtent,
        ),
      );
    }
  }

  (List<Widget>, double?) buildBody(BuildContext context, double height) {
    _heroIndex = 0;
    final l10n = AppLocalizations.of(context)!;
    if (!init) return (const [], null);

    if (today.isEmpty &&
        data.syncStore.needsSync &&
        data.syncStore.timetable.isEmpty) {
      return ([_HeroMessage(l10n.wear_sync_with_phone, height)], null);
    }

    final tests = _upcomingTests();
    final grades = _newGrades();
    final surprise = data.syncStore.surpriseGrades;
    final testsSection = [
      if (tests.isNotEmpty) _SectionTitle(l10n.wear_next_week),
      ...tests.map((l) => _TestCard(l)),
    ];
    final gradesSection = [
      if (grades.isNotEmpty || surprise > 0)
        _SectionTitle(l10n.wear_new_grades),
      if (surprise > 0) const _SurpriseGradesCard(),
      ...grades.map((g) => _GradeCard(g)),
    ];

    if (today.isEmpty) {
      platform.invokeMethod('activity_cancel');
      final nextDays = _upcomingDays(context);
      return (
        [
          _NoSchoolHero(height: height * 0.75, now: now),
          ...nextDays,
          ...testsSection,
          ...gradesSection,
        ],
        null,
      );
    }

    final (hero, progress) = buildSchoolDayHero(context, height);
    final current = today.getCurrentLesson(now);
    final past = today.where((l) => l != current && l.end.isBefore(now));
    final upcoming = today.where((l) => l != current && !l.end.isBefore(now));
    _heroIndex = past.length;

    _LessonPage page(LessonCacheModel l, bool isPast) => _LessonPage(
      height: height,
      lesson: l,
      number: today.getLessonNo(l),
      past: isPast,
    );

    return (
      [
        ...past.map((l) => page(l, true)),
        hero,
        ...upcoming.map((l) => page(l, false)),
        ..._upcomingDays(context),
        ...gradesSection,
        ...testsSection,
      ],
      progress,
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return BlocBuilder<WearSyncCubit, WearSyncState>(
      builder: (context, syncState) {
        final (body, progress) = buildBody(context, size.height);
        var snapIndex = 0;
        final children = [
          for (final w in body)
            w is _SectionTitle
                ? w
                : KeyedSubtree(key: _snapKey(snapIndex++), child: w),
        ];
        WidgetsBinding.instance.addPostFrameCallback((_) => _anchorHero());

        return AmbientMode(
          builder: (context, mode, child) => Scaffold(
            backgroundColor: mode == WearMode.active
                ? wearStyle.colors.background
                : wearStyle.colors.backgroundAmoled,
            body: Stack(
              children: [
                // Hidden until the first jump to the hero, a frame late.
                Opacity(
                  opacity: _heroOffset == null ? 0 : 1,
                  child: NotificationListener<ScrollEndNotification>(
                    onNotification: (_) {
                      WidgetsBinding.instance.addPostFrameCallback(
                        (_) => _snapToNearest(),
                      );
                      return false;
                    },
                    child: SingleChildScrollView(
                      controller: _scrollController,
                      padding: EdgeInsets.fromLTRB(
                        _listPadding,
                        0,
                        _listPadding,
                        size.height / 4,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: children,
                      ),
                    ),
                  ),
                ),
                if (progress != null)
                  IgnorePointer(
                    child: CustomPaint(
                      painter: CircularProgressPainter(
                        progress: progress,
                        strokeWidth: 5,
                        color: wearStyle.colors.accent,
                        trackColor: wearStyle.colors.accent.withAlpha(38),
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                if (syncState.isSyncing)
                  Positioned.fill(
                    child: Container(
                      color: wearStyle.colors.background.withValues(alpha: 0.8),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(
                              width: 32,
                              height: 32,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              AppLocalizations.of(context)!.wear_syncing,
                              style: wearStyle.fonts.B_16R.apply(
                                color: wearStyle.colors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _messageSub?.cancel();
    timer?.cancel();
    _rotarySub?.cancel();
    _scrollController.dispose();
    disposed = true;
    super.dispose();
  }
}
