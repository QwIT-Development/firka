import 'dart:async';
import 'dart:io';
import 'package:firka/core/bloc/toast_cubit.dart';
import 'package:firka/core/news.dart';
import 'package:firka/ui/components/common_bottom_sheets.dart';
import 'package:firka/app/app_state.dart';
import 'package:firka/services/progress_notification_service.dart';
import 'package:firka/ui/theme/style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart';
import 'package:firka/data/widget.dart';

import 'package:firka/core/bloc/profile_picture_cubit.dart';
import 'package:firka/core/bloc/settings_cubit.dart';
import 'package:firka/core/state/firka_state.dart';

bool _fetching = false;
bool _prefetched = false;
DateTime? _lastPrefetchAt;

// A brief resume->pause->resume blip (screenshot, notification shade, etc.)
// used to re-trigger a full year-long resync every time. Cooldown avoids it.
const _prefetchCooldown = Duration(minutes: 2);

class HomeScreen extends StatefulWidget {
  final Widget child;

  const HomeScreen({super.key, required this.child});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends FirkaState<HomeScreen>
    with WidgetsBindingObserver {
  bool _disposed = false;
  bool _hasCompletedFirstPrefetch = false;

  void _setupNotificationListener() {
    final notificationChannel = MethodChannel('firka.app/notifications');

    notificationChannel.setMethodCallHandler((call) async {
      if (call.method == 'onNotificationTapped') {
        logger.info('Notification tapped: ${call.arguments}');
        final args = call.arguments as Map<Object?, Object?>?;
        if (args == null) return;
        final action = args['action'] as String?;
        final route = args['route'] as String?;
        if (action != null || route != null) {
          logger.info('Navigating to timetable from notification');
          appRouter?.go('/timetable');
        }
      }
    });
  }

  void prefetch() async {
    if (_prefetched || _fetching) return;

    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle != null && lifecycle != AppLifecycleState.resumed) {
      logger.info(
        '[Home] prefetch: App is in background, deferring to foreground',
      );
      return;
    }

    setState(() {
      _fetching = true;
    });
    try {
      await initData.client!.renewCache(reInit: true);

      if (Platform.isAndroid) {
        await WidgetCacheHelper.updateWidgetCacheFromIsar();
      }
    } catch (e) {
      if (_disposed) return;
      (context);
    } finally {
      _hasCompletedFirstPrefetch = true;
      _lastPrefetchAt = DateTime.now();
      if (!_disposed) {
        setState(() {
          _prefetched = true;
          _fetching = false;
        });
      }
    }
  }

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _setupNotificationListener();

    prefetch();
    _showNews();
  }

  /// Pops up this version's update note and the news not shown yet, one
  /// after the other.
  Future<void> _showNews() async {
    await WidgetsBinding.instance.waitUntilFirstFrameRasterized;
    final news = await refreshNews();
    if (news == null) return;
    final seen = seenNews();
    final toShow = newsToShow(news, seen, initData.packageInfo.version);
    // Marked before showing so a closed app does not show them again. On the
    // first fetch the news from before then count as seen.
    await markNewsSeen([
      ...toShow,
      if (seen == null) ...news.where((n) => n.version == null),
    ]);
    for (final item in toShow) {
      if (!mounted) return;
      await showNewsBottomSheet(context, initData, item);
    }
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    return BlocListener<SettingsCubit, SettingsState>(
      listener: (context, state) {
        if (mounted) setState(() {});
      },
      child: BlocListener<ProfilePictureCubit, ProfilePictureState>(
        listener: (context, state) {
          if (mounted) setState(() {});
        },
        child: BlocListener<ToastCubit, ToastState>(
          listener: (context, state) {
            if (mounted) setState(() {});
            if (state.type == .none) {
              initData.homeRefreshCubit.requestRefresh();
            }
          },
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: Container(
              decoration: BoxDecoration(
                color: appStyle.colors.backgroundLinearGradient == null
                    ? appStyle.colors.background
                    : null,
                gradient: appStyle.colors.backgroundLinearGradient,
              ),
              child: SafeArea(
                child: SizedBox(
                  height: MediaQuery.of(context).size.height,
                  child: Stack(
                    children: [widget.child, ?(_toastOverlay(context))],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget? _toastOverlay(BuildContext context) {
    final toast = context.watch<ToastCubit>().state;
    if (toast.type == .fetching && !_hasCompletedFirstPrefetch) {
      return null;
    }
    return toast.buildWidget(context);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state != AppLifecycleState.resumed || _disposed) return;

    unawaited(ProgressNotificationService.checkAndStartOnAppOpen());

    final lastPrefetch = _lastPrefetchAt;
    if (lastPrefetch != null &&
        DateTime.now().difference(lastPrefetch) < _prefetchCooldown) {
      logger.info(
        '[Home] App resumed to foreground, skipping prefetch (within cooldown)',
      );
      return;
    }

    logger.info('[Home] App resumed to foreground, re-running prefetch');
    _prefetched = false;
    prefetch();
    setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    _disposed = true;
    _fetching = false;
    _prefetched = false;
    super.dispose();
  }
}
