import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:firka/services/local_notification_service.dart';
import 'package:firka_plugin_core/firka_plugin_core.dart';
import 'package:firka_plugin_core/wit.dart' as wit;
import 'package:firka/ui/theme/scroll_behavior.dart';
import 'package:firka/app/app_state.dart';
import 'package:firka/app/initialization.dart';
import 'package:firka/core/bloc/home_refresh_cubit.dart';
import 'package:firka/core/settings.dart';
import 'package:firka/core/bloc/profile_picture_cubit.dart';
import 'package:firka/core/bloc/toast_cubit.dart';
import 'package:firka/core/bloc/settings_cubit.dart';
import 'package:firka/core/bloc/theme_cubit.dart';
import 'package:firka/core/firka_bundle.dart';
import 'package:firka/routing/app_router.dart';
import 'package:firka/services/shake_detector.dart';
import 'package:firka/services/wear_sync_helper.dart';
import 'package:firka/ui/theme/style.dart';
import 'package:firka/ui/phone/pages/extras/main_wear_pair.dart';
import 'package:firka/l10n/app_localizations.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

class InitializationScreen extends StatefulWidget {
  const InitializationScreen({super.key});

  @override
  State<InitializationScreen> createState() => _InitializationScreenState();
}

class _InitializationScreenState extends State<InitializationScreen>
    with WidgetsBindingObserver {
  GoRouter? _router;
  final Future<void> _init = initializeApp();
  late final _shake = ShakeDetector(_openFeedback);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _shake.stop();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_router == null) return;
    if (state == AppLifecycleState.resumed) {
      _shake.start();
      unawaited(
        initData.plugins.dispatch(const AppLifecycleHook(wit.AppState.resumed)),
      );
    } else if (state == AppLifecycleState.paused) {
      _shake.stop();
      unawaited(
        initData.plugins.dispatch(const AppLifecycleHook(wit.AppState.paused)),
      );
    }
  }

  /// shaking the phone opens the feedback form, unless it is already open
  void _openFeedback() {
    final router = _router;
    if (router == null) return;
    if (router.routerDelegate.currentConfiguration.uri.path == '/feedback') {
      return;
    }
    router.push('/feedback');
  }

  ThemeData _buildTheme(FirkaStyle style) {
    return ThemeData(
      scaffoldBackgroundColor: style.colors.background,
      canvasColor: style.colors.background,
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.transparent,
      ),
      colorScheme: ColorScheme.fromSeed(
        seedColor: style.colors.accent,
        brightness: style.isLight ? Brightness.light : Brightness.dark,
        surface: style.colors.card,
      ),
      useMaterial3: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _init,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done) {
          if (snapshot.hasError) {
            initDone = false;

            logger.shout(
              "Error in InitializationScreen",
              snapshot.error.toString(),
              snapshot.stackTrace,
            );

            FlutterNativeSplash.remove();

            return MaterialApp(
              key: const ValueKey('errorPage'),
              scrollBehavior: const FirkaScrollBehavior(),
              home: DefaultAssetBundle(
                bundle: FirkaBundle(),
                child: Scaffold(
                  body: Center(
                    child: Text(
                      'Error initializing app: ${snapshot.error}',
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                ),
              ),
            );
          }

          FlutterNativeSplash.remove();

          if (Platform.isAndroid) {
            WatchSyncHelper.setWearSyncMethodCallHandler();
          }

          if (!initData.hasWatchListener) {
            initData.hasWatchListener = true;

            WatchSyncHelper.onWatchMessage = (msg) {
              logger.finest("WatchOS IPC [Watch -> Phone]: ${msg["id"]}");

              switch (msg["id"]) {
                case "ping":
                  logger.finest("WatchOS IPC [Phone -> Watch]: pong");
                  unawaited(WatchSyncHelper.sendMessageToWatch({'id': 'pong'}));
                  _router?.go('/home');
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    final ctx = navigatorKey.currentContext;
                    if (ctx != null && ctx.mounted) {
                      logger.info('Watch init_data: ${jsonEncode(msg)}');
                      showWearBottomSheet(ctx, initData, msg['model']);
                    }
                  });
                  break;
                case "init_done":
                case "sync_done":
                  final ctx = navigatorKey.currentContext;
                  if (ctx != null && ctx.mounted) {
                    ScaffoldMessenger.of(ctx).hideCurrentSnackBar();
                  }
                  initData.dismissWearPairingSheet?.call();
                  initData.dismissWearPairingSheet = null;
                  break;
              }
            };

            if (Platform.isAndroid) {
              WatchSyncHelper.watchMessageStream.listen((msg) async {
                WatchSyncHelper.onWatchMessage?.call(msg);
                if (msg['id'] == 'request_sync' &&
                    initDone &&
                    isWearOsSupportEnabled()) {
                  final ctx = navigatorKey.currentContext;
                  if (ctx != null && ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(content: Text(initData.l10n.wear_syncing)),
                    );
                  }
                  await WatchSyncHelper.runWearSyncInForeground(
                    initData.client!,
                  );
                }
              });
              if (isWearOsSupportEnabled()) {
                unawaited(() async {
                  // a full sync started here competes with the first frame
                  await WidgetsBinding.instance.waitUntilFirstFrameRasterized;
                  try {
                    await WatchSyncHelper.startWearSyncServiceWithFreshCache(
                      initData.client!,
                      initData.appDir.path,
                    );
                  } catch (e) {
                    logger.warning(
                      '[Init] Failed to start Wear sync service on launch: $e',
                    );
                  }
                }());
              }
            }
          }

          if (_router == null) {
            _router = createAppRouter();
            appRouter = _router;
            _shake.start();
            unawaited(
              WidgetsBinding.instance.endOfFrame.then(
                (_) => LocalNotificationService.openLaunchLink(),
              ),
            );
          }

          final themeCubit = initData.themeCubit;
          final settingsCubit = initData.settingsCubit;
          final profilePictureCubit = initData.profilePictureCubit;
          final reauthCubit = initData.toastCubit;
          final homeRefreshCubit = initData.homeRefreshCubit;
          return MultiBlocProvider(
            providers: [
              BlocProvider<ThemeCubit>.value(value: themeCubit),
              BlocProvider<SettingsCubit>.value(value: settingsCubit),
              BlocProvider<ProfilePictureCubit>.value(
                value: profilePictureCubit,
              ),
              BlocProvider<ToastCubit>.value(value: reauthCubit),
              BlocProvider<HomeRefreshCubit>.value(value: homeRefreshCubit),
            ],
            child: BlocBuilder<ThemeCubit, ThemeState>(
              builder: (context, themeState) {
                final isLight = themeState.isLightMode;
                final overlay = SystemUiOverlayStyle(
                  statusBarColor: Colors.transparent,
                  statusBarIconBrightness: isLight
                      ? Brightness.dark
                      : Brightness.light,
                  statusBarBrightness: isLight
                      ? Brightness.light
                      : Brightness.dark,
                  systemStatusBarContrastEnforced: false,
                );

                final themeMode = isLight ? ThemeMode.light : ThemeMode.dark;

                final fallbackBg = isLight
                    ? lightStyle.colors.background
                    : darkStyle.colors.background;

                SystemChrome.setSystemUIOverlayStyle(overlay);

                return MaterialApp.router(
                  title: 'Firka',
                  scrollBehavior: const FirkaScrollBehavior(),
                  key: const ValueKey('firkaApp'),
                  routerConfig: _router!,
                  theme: _buildTheme(lightStyle),
                  darkTheme: _buildTheme(darkStyle),
                  themeMode: themeMode,
                  localizationsDelegates: const [
                    AppLocalizations.delegate,
                    GlobalMaterialLocalizations.delegate,
                    GlobalWidgetsLocalizations.delegate,
                  ],
                  supportedLocales: AppLocalizations.supportedLocales,
                  builder: (context, child) {
                    return AnnotatedRegion<SystemUiOverlayStyle>(
                      value: overlay,
                      child: ColoredBox(
                        color: fallbackBg,
                        child: child ?? const SizedBox.shrink(),
                      ),
                    );
                  },
                );
              },
            ),
          );
        }

        return MaterialApp(
          scrollBehavior: const FirkaScrollBehavior(),
          home: DefaultAssetBundle(
            bundle: FirkaBundle(),
            child: Scaffold(
              backgroundColor: const Color(0xFF7CA120),
              body: Container(),
            ),
          ),
        );
      },
    );
  }
}
