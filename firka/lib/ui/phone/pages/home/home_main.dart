import 'dart:async';

import 'package:firka/ui/components/dave_refresh.dart';
import 'package:firka_common/data/last_seen.dart';
import 'package:firka_common/data/models/grade_cache_model.dart';
import 'package:firka_common/data/models/lesson_cache_model.dart';
import 'package:firka/core/news.dart';
import 'package:firka_common/ui/shared/back_header.dart';
import 'package:firka/core/last_seen_helper.dart';
import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/core/settings.dart';
import 'package:firka/services/wear_sync_helper.dart';
import 'package:firka/core/settings/settings_schema.dart';
import 'package:firka/ui/phone/screens/surprise_grades/surprise_grades_screen.dart';
import 'package:firka/ui/phone/widgets/info_card.dart';
import 'package:firka/ui/phone/widgets/lesson_slider.dart';
import 'package:firka_common/data/util.dart';
import 'package:isar_community/isar.dart';
import 'package:firka/core/extensions.dart';
import 'package:firka/ui/shared/dave_mascot.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:firka/core/debug_helper.dart';
import 'package:firka/core/state/firka_state.dart';
import 'package:firka/app/app_state.dart';
import 'package:firka/core/bloc/home_refresh_cubit.dart';
import 'package:firka/core/bloc/toast_cubit.dart';
import 'package:firka/plugins/plugin_manager.dart';
import 'package:firka/plugins/ui/plugin_ui_bus.dart';
import 'package:firka/plugins/ui/plugin_view.dart';
import 'package:firka_plugin_core/wit.dart' as wit;
import 'package:firka/ui/theme/style.dart';
import '../../widgets/home_main_welcome.dart';

class HomeMainScreen extends StatefulWidget {
  final AppInitialization data;

  /// Opened from "Több" over the whole screen, with a back header
  final bool pushed;

  const HomeMainScreen(this.data, {this.pushed = false, super.key});

  @override
  State<HomeMainScreen> createState() => _HomeMainScreen();
}

class _HomeMainScreen extends FirkaState<HomeMainScreen> {
  _HomeMainScreen();

  // After the first frame, newly inserted notice groups fade in.
  // Groups present on the initial paint (warm cache) stay instant.
  bool _fadeNewInserts = false;

  List<(LoadedPlugin, wit.HomeCard)> _pluginCards = const [];
  StreamSubscription<({String plugin, String surface})>? _invalidations;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _seedLastSeen();
      if (mounted) setState(() => _fadeNewInserts = true);
    });
    widget.data.plugins.addListener(_loadPluginCards);
    _invalidations = PluginUiBus.instance.invalidations
        .where((i) => i.surface.startsWith('card:'))
        .listen((_) => _loadPluginCards());
    _loadPluginCards();
  }

  @override
  void dispose() {
    widget.data.plugins.removeListener(_loadPluginCards);
    _invalidations?.cancel();
    super.dispose();
  }

  Future<void>? _cardsLoading;
  bool _cardsStale = false;

  /// A sync asks for a refresh after every kind it saves; plugins are asked
  /// once for all of them, plus once more if a request came in meanwhile
  Future<void> _loadPluginCards() {
    if (_cardsLoading != null) {
      _cardsStale = true;
      return _cardsLoading!;
    }
    return _cardsLoading = () async {
      try {
        do {
          _cardsStale = false;
          final token = widget.data.client?.cache.token;
          if (token == null) break;
          final cards = await widget.data.plugins.homeCards(
            token.key,
            token.toSession().platform,
          );
          if (mounted) setState(() => _pluginCards = cards);
        } while (_cardsStale && mounted);
      } finally {
        _cardsLoading = null;
      }
    }();
  }

  Future<void> _onCardEvent(
    LoadedPlugin plugin,
    wit.HomeCard card,
    String handler,
    wit.EventData data,
  ) async {
    try {
      final tree = await widget.data.plugins.runtime.handleEvent(
        plugin.id,
        wit.UiEvent(surface: 'card:${card.id}', handler: handler, data: data),
      );
      if (tree == null || !mounted) return;
      setState(() {
        _pluginCards = [
          for (final c in _pluginCards)
            c.$1 == plugin && c.$2.id == card.id
                ? (plugin, wit.HomeCard(id: card.id, at: card.at, tree: tree))
                : c,
        ];
      });
    } catch (e, st) {
      logger.warning('[Plugins] ${plugin.id} card event failed: $e', e, st);
    }
  }

  List<GradeCacheModel> _newGrades() {
    if (!Settings.surpriseGrades.value) return const [];

    final account = widget.data.settings.selectedAccountKey;
    final seen = LastSeenHelper.get(account, LastSeenHelper.grades);
    if (seen == null) return const [];

    return LastSeen.newerThan(
      widget.data.client!.cache.getGrades().findAllSync(),
      seen,
    );
  }

  Future<void> _seedLastSeen() async {
    final account = widget.data.settings.selectedAccountKey;
    final existing = LastSeenHelper.get(account, LastSeenHelper.grades);
    if (existing != null) return;

    final newest = LastSeen.newestOf(
      widget.data.client!.cache.getGrades().findAllSync(),
    );
    if (newest == null) return;

    await LastSeenHelper.set(account, LastSeenHelper.grades, newest);
  }

  void _openNewGrades(List<GradeCacheModel> grades) async {
    if (grades.isEmpty) return;

    final revealed = <int>{};
    await Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (context) => SurpriseGradesScreen(
          grades,
          widget.data.l10n,
          onRevealed: (g) => revealed.add(g.cacheKey),
        ),
      ),
    );

    final newest = revealed.length == grades.length
        ? LastSeen.newestOf(grades)
        : null;
    if (newest != null) {
      await LastSeenHelper.set(
        widget.data.settings.selectedAccountKey,
        LastSeenHelper.grades,
        newest,
      );
      if (isWearOsSupportEnabled()) {
        unawaited(
          WatchSyncHelper.runWearSyncInForeground(
            widget.data.client!,
          ).catchError((Object e) => logger.warning('Wear sync failed: $e')),
        );
      }
    }

    if (mounted) setState(() {});
  }

  void _onRefreshRequested(BuildContext context) async {
    final cubit = context.read<HomeRefreshCubit>();
    await _seedLastSeen();
    await _loadPluginCards();
    if (mounted) {
      setState(() {});
      cubit.onRefreshComplete();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<HomeRefreshCubit, HomeRefreshState>(
      listenWhen: (previous, current) =>
          current.refreshTrigger != previous.refreshTrigger,
      listener: (context, state) {
        _onRefreshRequested(context);
      },
      child: BlocBuilder<ToastCubit, ToastState>(
        buildWhen: (previous, current) => previous.type != current.type,
        builder: (context, toastState) => _buildContent(context, toastState),
      ),
    );
  }

  Widget _buildContent(BuildContext context, ToastState toastState) {
    final now = timeNow();
    final student = widget.data.client!.cache.findStudentOrNull();
    final newGrades = _newGrades();
    final infoItems = widget.data.client!.cache.getMessages().findAllSync();
    final gradeItems = LastSeenHelper.openedGrades(
      widget.data.settings.selectedAccountKey,
      widget.data.client!.cache.getGrades().findAllSync(),
    );
    final testItems = widget.data.client!.cache.getTests().findAllSync();
    final homeworkItems = widget.data.client!.cache
        .getHomeworks()
        .findAllSync();
    final omissionItems = widget.data.client!.cache
        .getOmissions()
        .findAllSync()
        .groupList((o) => o.lesson.loadAndGet()!.start);
    // builders, not widgets: a card reads its subject from the database when
    // it is made, and the list only makes the ones scrolled into view
    final noticeBoardWidgets = <(Widget Function(), DateTime)>[];
    final todayLesson = widget.data.client!.cache
        .getClassLessons()
        .on(now)
        .sortByStart()
        .findAllSync();

    for (final item in infoItems) {
      noticeBoardWidgets.add((
        () => InfoCard.messageItem(item),
        item.createdAt,
      ));
    }

    for (final test in testItems) {
      noticeBoardWidgets.add((() => InfoCard.test(test), test.createdAt));
    }

    for (final grade in gradeItems) {
      noticeBoardWidgets.add((
        () => InfoCard.gradeSubj(grade),
        grade.createdAt,
      ));
    }

    for (final entry in homeworkItems) {
      noticeBoardWidgets.add((() => InfoCard.homework(entry), entry.createdAt));
    }

    for (final entry in omissionItems.entries) {
      noticeBoardWidgets.add((() => InfoCard.omission(entry.value), entry.key));
    }

    for (final (plugin, card) in _pluginCards) {
      noticeBoardWidgets.add((
        () => PluginTreeView(
          key: ValueKey('plugin-card:${plugin.id}/${card.id}'),
          tree: card.tree,
          pluginDir: plugin.info.dir,
          onEvent: (handler, data) => _onCardEvent(plugin, card, handler, data),
        ),
        DateTime.fromMillisecondsSinceEpoch(card.at),
      ));
    }

    noticeBoardWidgets.sort(
      (item1, item2) => item2.$2.difference(item1.$2).inMilliseconds,
    );

    final testsTomorrow =
        testItems
            .where(
              (test) =>
                  test.lesson.loadAndGet() != null &&
                  test.lesson.loadAndGet()!.start.isAfter(
                    now.getMidnight().add(Duration(hours: 23, minutes: 59)),
                  ) &&
                  test.lesson.loadAndGet()!.start.isBefore(
                    now.getMidnight().add(Duration(days: 2)),
                  ),
            )
            .toList()
          ..sort(
            (a, b) => a.lesson.value!.start.compareTo(b.lesson.value!.start),
          );

    final bodyEmpty = todayLesson.isEmpty && noticeBoardWidgets.isEmpty;
    final showInnerSpinner =
        toastState.type == ActiveToastType.fetching && bodyEmpty;

    final top = <Widget>[
      SizedBox(height: 24),
      if (widget.pushed) BackHeader(widget.data.l10n.home),
      _FadeInWhenLoaded(
        loaded: student != null,
        child: student != null
            ? WelcomeWidget(widget.data.l10n, now, student, todayLesson)
            : const SizedBox.shrink(),
      ),
      SizedBox(height: 40),
      if (showInnerSpinner)
        SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.35,
          child: const Center(child: DaveLoading()),
        ),
      _FadeInWhenLoaded(
        loaded: todayLesson.isNotEmpty || newGrades.isNotEmpty,
        child: LessonSlider(
          todayLesson,
          testsTomorrow,
          newGrades: newGrades,
          onNewGradesTap: () => _openNewGrades(newGrades),
        ),
      ),
      SizedBox(height: 24),
    ];
    final days = noticeBoardWidgets.groupList((e) => e.$2).entries.toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: DaveRefresh(
        onRefresh: () {
          unawaited(showNewNews());
          return widget.data.client!.refreshHomeFeed();
        },
        notificationPredicate: (ScrollNotification notification) {
          return notification.depth == 0;
        },
        triggerMode: RefreshIndicatorTriggerMode.onEdge,
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          clipBehavior: Clip.none,
          itemCount: top.length + days.length,
          itemBuilder: (context, i) {
            if (i < top.length) return top[i];
            final day = days[i - top.length];
            return _FadeInOnInsert(
              key: ValueKey(day.key),
              animate: _fadeNewInserts,
              child: Column(
                spacing: 10,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    day.key.format(widget.data.l10n, FormatMode.main),
                    style: appStyle.fonts.B_16R.apply(
                      color: appStyle.colors.textSecondary,
                    ),
                  ),
                  ...day.value.map((v) => v.$1()),
                  SizedBox(height: 10),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Fades in when [loaded] flips from false to true. First paint with data is instant.
class _FadeInWhenLoaded extends StatelessWidget {
  const _FadeInWhenLoaded({required this.loaded, required this.child});

  final bool loaded;
  final Widget child;

  static const _duration = Duration(milliseconds: 300);

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: _duration,
      switchInCurve: Curves.easeOut,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.04),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: loaded
          ? KeyedSubtree(key: const ValueKey("content"), child: child)
          : const SizedBox.shrink(key: ValueKey("empty")),
    );
  }
}

/// Fades newly inserted list sections. Skips animation when [animate] is false (warm cache).
class _FadeInOnInsert extends StatefulWidget {
  const _FadeInOnInsert({
    super.key,
    required this.animate,
    required this.child,
  });

  final bool animate;
  final Widget child;

  @override
  State<_FadeInOnInsert> createState() => _FadeInOnInsertState();
}

class _FadeInOnInsertState extends State<_FadeInOnInsert>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
      value: widget.animate ? 0 : 1,
    );
    final curved = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _opacity = curved;
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(curved);
    if (widget.animate) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}
