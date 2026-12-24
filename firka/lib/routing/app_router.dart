import 'package:firka/ui/phone/pages/home/home_omissions.dart';
import 'package:firka_common/data/models/subject_cache_model.dart';
import 'package:flutter/material.dart';
import 'package:firka/core/firka_bundle.dart';
import 'package:firka/app/app_state.dart';
import 'package:firka/core/settings.dart';
import 'package:firka/core/settings/settings_ui.dart';
import 'package:firka/ui/phone/pages/home/home_grades.dart';
import 'package:firka/ui/phone/pages/home/home_grades_subject.dart';
import 'package:firka/ui/phone/pages/home/home_main.dart';
import 'package:firka/ui/phone/pages/home/home_timetable.dart';
import 'package:firka/ui/phone/pages/home/home_timetable_mo.dart';
import 'package:firka/ui/phone/screens/calendar_sync/calendar_sync_screen.dart';
import 'package:firka/ui/phone/screens/grade_backup/grade_backup_screen.dart';
import 'package:firka/ui/phone/screens/welcome_message/welcome_message_screen.dart';
import 'package:firka/ui/phone/screens/debug/debug_screen.dart';
import 'package:firka/ui/phone/pages/error/error_page.dart';
import 'package:firka/ui/phone/screens/feedback/feedback_screen.dart';
import 'package:firka/ui/phone/screens/login/login_screen.dart';
import 'package:firka/ui/phone/screens/home/home_screen.dart';
import 'package:firka/ui/phone/screens/settings/settings_screen.dart';
import 'package:firka/ui/phone/screens/grade_colors/grade_colors_screen.dart';
import 'package:firka/ui/phone/screens/subjects/subject_customize_screen.dart';
import 'package:firka/ui/phone/screens/account/account_screen.dart';
import 'package:firka/ui/phone/screens/messages/messages_screen.dart';
import 'package:firka/ui/phone/screens/news/news_screen.dart';
import 'package:firka/ui/phone/screens/subjects/subjects_screen.dart';
import 'package:firka/ui/phone/screens/theme_editor/theme_editor_screen.dart';
import 'package:firka/ui/phone/screens/qr_reader/qr_reader_screen.dart';
import 'package:firka/ui/phone/screens/themes/theme_screen.dart';
import 'package:firka/ui/phone/screens/themes/themes_screen.dart';
import 'package:firka/ui/phone/screens/themes/user_theme.dart';
import 'package:firka/plugins/ui/plugin_view.dart';
import 'package:firka/routing/nav_layout.dart';
import 'package:firka/routing/chart_interaction_scope.dart';
import 'package:firka/routing/shell_with_nav_bar.dart';
import 'package:firka/routing/swipable_navigator_container.dart';
import 'package:firka/ui/theme/style.dart';
import 'package:go_router/go_router.dart';

GoRouter createAppRouter() {
  final pluginBranches = initData.plugins.screens.map((s) => s.navKey).toList()
    ..sort();
  pluginBranchKeys = pluginBranches;
  final subjectRoute = GoRoute(
    path: 'subject',
    builder: (context, state) {
      return DefaultAssetBundle(
        bundle: FirkaBundle(),
        child: HomeGradesSubjectScreen.subject(
          state.extra as SubjectCacheModel,
        ),
      );
    },
  );

  return GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: _initialLocation,
    redirect: _redirect,
    routes: [
      GoRoute(
        path: '/error',
        builder: (context, state) {
          final exception = state.extra is String
              ? state.extra as String
              : 'Unknown error';
          return DefaultAssetBundle(
            bundle: FirkaBundle(),
            child: ErrorPage(key: state.pageKey, exception: exception),
          );
        },
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => DefaultAssetBundle(
          bundle: FirkaBundle(),
          child: LoginScreen(initData, key: state.pageKey),
        ),
      ),
      GoRoute(
        path: '/login_page',
        builder: (context, state) => DefaultAssetBundle(
          bundle: FirkaBundle(),
          child: LoginScreen(initData, key: state.pageKey),
        ),
      ),
      GoRoute(
        path: '/feedback',
        builder: (context, state) => DefaultAssetBundle(
          bundle: FirkaBundle(),
          child: FeedbackScreen(
            initData,
            error: state.extra as String?,
            key: state.pageKey,
          ),
        ),
      ),
      GoRoute(
        path: '/calendar_sync',
        builder: (context, state) => DefaultAssetBundle(
          bundle: FirkaBundle(),
          child: CalendarSyncScreen(initData, key: state.pageKey),
        ),
      ),
      GoRoute(
        path: '/grade_backup',
        builder: (context, state) => DefaultAssetBundle(
          bundle: FirkaBundle(),
          child: GradeBackupScreen(initData, key: state.pageKey),
        ),
      ),
      GoRoute(
        path: '/welcome_message',
        builder: (context, state) => DefaultAssetBundle(
          bundle: FirkaBundle(),
          child: WelcomeMessageScreen(initData, key: state.pageKey),
        ),
      ),
      GoRoute(
        path: '/debug',
        builder: (context, state) => DefaultAssetBundle(
          bundle: FirkaBundle(),
          child: DebugScreen(initData, key: state.pageKey),
        ),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) {
          final items = state.extra != null
              ? state.extra! as List<SettingsUiNode>
              : buildSettingsTree(initData.l10n).children;
          return DefaultAssetBundle(
            bundle: FirkaBundle(),
            child: SettingsScreen(initData, items, key: state.pageKey),
          );
        },
      ),
      GoRoute(
        path: '/themes',
        builder: (context, state) => DefaultAssetBundle(
          bundle: FirkaBundle(),
          child: ThemesScreen(
            initData,
            importLink: state.extra is String ? state.extra as String : null,
            key: state.pageKey,
          ),
        ),
      ),
      GoRoute(
        path: '/qr_reader',
        builder: (context, state) => DefaultAssetBundle(
          bundle: FirkaBundle(),
          child: QrReaderScreen(initData, key: state.pageKey),
        ),
      ),
      GoRoute(
        path: '/theme',
        builder: (context, state) {
          // go_router drops `extra` on a rebuild without one (a hot restart,
          // or toggling the inspector), and there is no theme to show without
          // it — fall back to the list rather than throwing a type error.
          final args = state.extra;
          if (args is! ThemeScreenArgs) {
            return DefaultAssetBundle(
              bundle: FirkaBundle(),
              child: ThemesScreen(initData, key: state.pageKey),
            );
          }
          return DefaultAssetBundle(
            bundle: FirkaBundle(),
            child: ThemeScreen(initData, args, key: state.pageKey),
          );
        },
      ),
      GoRoute(
        path: '/account',
        builder: (context, state) => DefaultAssetBundle(
          bundle: FirkaBundle(),
          child: AccountScreen(initData, key: state.pageKey),
        ),
      ),
      GoRoute(
        path: '/messages',
        builder: (context, state) => DefaultAssetBundle(
          bundle: FirkaBundle(),
          child: MessagesScreen(initData, key: state.pageKey),
        ),
      ),
      GoRoute(
        path: '/news',
        builder: (context, state) => DefaultAssetBundle(
          bundle: FirkaBundle(),
          child: NewsScreen(initData, key: state.pageKey),
        ),
      ),
      GoRoute(
        path: '/plugin/:id/:screen',
        builder: (context, state) => DefaultAssetBundle(
          bundle: FirkaBundle(),
          child: Scaffold(
            backgroundColor: appStyle.colors.background,
            body: SafeArea(
              child: PluginScreenPage(
                pluginId: state.pathParameters['id']!,
                screenId: state.pathParameters['screen']!,
              ),
            ),
          ),
        ),
      ),
      // A main page kept in "Több" opens over the whole screen
      GoRoute(
        path: '/more/:page',
        builder: (context, state) => DefaultAssetBundle(
          bundle: FirkaBundle(),
          child: Scaffold(
            backgroundColor: appStyle.colors.background,
            body: SafeArea(
              child: switch (state.pathParameters['page']) {
                'grades' => HomeGradesScreen(initData, pushed: true),
                'timetable' => HomeTimetableScreen(initData, pushed: true),
                'absences' => HomeOmissionsScreen(initData, pushed: true),
                _ => HomeMainScreen(initData, pushed: true),
              },
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/subjects',
        builder: (context, state) => DefaultAssetBundle(
          bundle: FirkaBundle(),
          child: SubjectsScreen(initData, key: state.pageKey),
        ),
      ),
      GoRoute(
        path: '/subject-customize',
        builder: (context, state) => DefaultAssetBundle(
          bundle: FirkaBundle(),
          child: SubjectCustomizeScreen(
            initData,
            state.extra as SubjectCacheModel,
            key: state.pageKey,
          ),
        ),
      ),
      GoRoute(
        path: '/grade-colors',
        builder: (context, state) => DefaultAssetBundle(
          bundle: FirkaBundle(),
          child: GradeColorsScreen(initData, key: state.pageKey),
        ),
      ),
      GoRoute(
        path: '/theme-editor',
        builder: (context, state) => DefaultAssetBundle(
          bundle: FirkaBundle(),
          child: ThemeEditorScreen(initData, key: state.pageKey),
        ),
      ),
      StatefulShellRoute(
        builder: (context, state, navigationShell) => DefaultAssetBundle(
          bundle: FirkaBundle(),
          child: HomeScreen(
            child: ShellWithNavBar(
              navigationShell: navigationShell,
              child: navigationShell,
            ),
          ),
        ),
        navigatorContainerBuilder: (context, navigationShell, children) {
          return ChartInteractionScope(
            child: SwipableNavigatorContainer(
              navigationShell: navigationShell,
              children: children,
            ),
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                pageBuilder: (context, state) => NoTransitionPage(
                  key: state.pageKey,
                  child: DefaultAssetBundle(
                    bundle: FirkaBundle(),
                    child: HomeMainScreen(initData),
                  ),
                ),
                routes: [
                  subjectRoute,
                  // Under /home so going back from a shared theme link lands
                  // on the home page
                  GoRoute(
                    path: 'import_theme',
                    parentNavigatorKey: navigatorKey,
                    builder: (context, state) => DefaultAssetBundle(
                      bundle: FirkaBundle(),
                      child: ThemesScreen(
                        initData,
                        importLink: Uri.https(
                          'firka.app',
                          '/theme',
                          state.uri.queryParameters,
                        ).toString(),
                        key: state.pageKey,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/grades',
                pageBuilder: (context, state) => NoTransitionPage(
                  key: state.pageKey,
                  child: DefaultAssetBundle(
                    bundle: FirkaBundle(),
                    child: HomeGradesScreen(initData),
                  ),
                ),
                routes: [subjectRoute],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/timetable',
                pageBuilder: (context, state) => NoTransitionPage(
                  key: state.pageKey,
                  child: DefaultAssetBundle(
                    bundle: FirkaBundle(),
                    child: HomeTimetableScreen(initData),
                  ),
                ),
                routes: [
                  GoRoute(
                    path: 'monthly',
                    pageBuilder: (context, state) => _viewSwitchPage(
                      key: state.pageKey,
                      child: DefaultAssetBundle(
                        bundle: FirkaBundle(),
                        child: HomeTimetableMonthlyScreen(initData),
                      ),
                    ),
                  ),
                  subjectRoute,
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/omissions',
                pageBuilder: (context, state) => NoTransitionPage(
                  key: state.pageKey,
                  child: DefaultAssetBundle(
                    bundle: FirkaBundle(),
                    child: HomeOmissionsScreen(initData),
                  ),
                ),
              ),
            ],
          ),
          // The pages below are tabs only while they are in the bottom bar
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/tab/messages',
                pageBuilder: (context, state) => NoTransitionPage(
                  key: state.pageKey,
                  child: DefaultAssetBundle(
                    bundle: FirkaBundle(),
                    child: MessagesScreen(initData, tab: true),
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/tab/account',
                pageBuilder: (context, state) => NoTransitionPage(
                  key: state.pageKey,
                  child: DefaultAssetBundle(
                    bundle: FirkaBundle(),
                    child: AccountScreen(initData, tab: true),
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/tab/settings',
                pageBuilder: (context, state) => NoTransitionPage(
                  key: state.pageKey,
                  child: DefaultAssetBundle(
                    bundle: FirkaBundle(),
                    child: SettingsScreen(
                      initData,
                      buildSettingsTree(initData.l10n).children,
                      tab: true,
                    ),
                  ),
                ),
              ),
            ],
          ),
          // One branch per plugin screen, so it can be a tab in the bar.
          // Plugins installed later get one the next time the app starts.
          for (final entry
              in pluginBranches.map(NavEntry.parse).cast<PluginNav>())
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: entry.path,
                  pageBuilder: (context, state) => NoTransitionPage(
                    key: state.pageKey,
                    child: DefaultAssetBundle(
                      bundle: FirkaBundle(),
                      child: PluginScreenPage(
                        pluginId: entry.pluginId,
                        screenId: entry.screenId,
                      ),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    ],
  );
}

String get _initialLocation {
  if (!initDone) return '/';
  if (initData.client == null) return '/login';
  return '/home';
}

/// What the settings link to when no account is logged in
const _noUserRoutes = {
  '/settings',
  '/themes',
  '/theme-editor',
  '/grade-colors',
  '/qr_reader',
};

/// Share link opened before the user could see it (init, login)
Map<String, String>? _pendingThemeLink;

String? _redirect(BuildContext context, GoRouterState state) {
  final location = state.matchedLocation;
  if (location == '/theme' && state.uri.queryParameters.containsKey('d')) {
    _pendingThemeLink = state.uri.queryParameters;
  }
  if (!initDone) return null;
  // people who can not log in need it the most
  if (location == '/feedback') return null;
  final hasTokens = initData.client != null;
  // the login screen's settings only show what works without an account
  if (!hasTokens && _noUserRoutes.contains(location)) return null;

  if (!hasTokens) {
    if (location != '/login') return '/login';
    return null;
  }

  if (hasTokens && location == '/login') {
    return '/home';
  }

  final pending = _pendingThemeLink;
  if (pending != null && (location == '/theme' || location == '/home')) {
    _pendingThemeLink = null;
    return Uri(path: '/home/import_theme', queryParameters: pending).toString();
  }

  if (location == '/' || location.isEmpty) {
    return '/home';
  }

  return null;
}

CustomTransitionPage<void> _viewSwitchPage({
  required LocalKey key,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: key,
    opaque: false,
    transitionDuration: const Duration(milliseconds: 300),
    reverseTransitionDuration: const Duration(milliseconds: 250),
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOut,
        reverseCurve: Curves.easeIn,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.04),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}
