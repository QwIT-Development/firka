import 'dart:convert';

import 'package:flutter/widgets.dart';

import 'package:firka/api/news_api.dart';
import 'package:firka/app/app_state.dart';
import 'package:firka/core/privacy.dart';
import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/core/settings/settings_schema.dart';
import 'package:firka/ui/components/firka_popup.dart';

/// The news from the last fetch, empty when there was none yet.
List<NewsItem> cachedNews() {
  try {
    return [
      for (final n in jsonDecode(Settings.newsCache.value) as List)
        NewsItem.fromJson(n as Map<String, dynamic>),
    ];
  } catch (_) {
    return const [];
  }
}

/// Fetches the news and keeps them for offline. Null when offline.
Future<List<NewsItem>?> refreshNews() async {
  try {
    final news = await fetchNews();
    await Settings.newsCache.set(
      jsonEncode([for (final n in news) n.toJson()]),
    );
    return news;
  } catch (e) {
    logger.fine('news fetch failed: $e');
    return null;
  }
}

/// Whether an update note is for [appVersion]. CI builds name the version
/// `<base>-<commit>`, so `1.3.0` matches `1.3.0-abc1234` too.
bool isForVersion(String noteVersion, String appVersion) =>
    appVersion == noteVersion || appVersion.startsWith('$noteVersion-');

/// What to pop up: the update note of this version first, then the news
/// not shown yet, oldest first. Update notes of other versions never pop up.
/// [seen] null means news were never fetched on this phone, then only the
/// update note shows, older news stay in the list. A news asking to accept
/// the privacy policy doesn't pop up if it was accepted after it came out,
/// at login for example.
List<NewsItem> newsToShow(
  List<NewsItem> news,
  Set<int>? seen,
  String appVersion, {
  DateTime? privacyAcceptedAt,
}) {
  final unseen = news.where(
    (n) =>
        !(seen?.contains(n.id) ?? false) &&
        !(privacyAcceptedAt != null &&
            !privacyAcceptedAt.isBefore(n.createdAt) &&
            _asksPrivacy(n)),
  );
  // after a long break only the newest privacy news asks, the older ones
  // are about policies that no longer apply
  final newestPrivacy = unseen
      .where(_asksPrivacy)
      .fold<NewsItem?>(
        null,
        (newest, n) => newest == null || n.createdAt.isAfter(newest.createdAt)
            ? n
            : newest,
      );
  final current = unseen.where((n) => !_asksPrivacy(n) || n == newestPrivacy);
  return [
    ...current.where(
      (n) => n.version != null && isForVersion(n.version!, appVersion),
    ),
    if (seen != null)
      ...current.where((n) => n.version == null).toList().reversed,
  ];
}

Set<int>? seenNews() {
  final raw = Settings.newsSeen.value;
  if (raw.isEmpty) return null;
  try {
    return {for (final id in jsonDecode(raw) as List) id as int};
  } catch (_) {
    return null;
  }
}

/// Remembers every item in [news] as seen, so none of them pops up again.
Future<void> markNewsSeen(Iterable<NewsItem> news) async {
  final seen = {...?seenNews(), for (final n in news) n.id};
  await Settings.newsSeen.set(jsonEncode(seen.toList()));
}

bool _asksPrivacy(NewsItem n) =>
    n.buttons.any((b) => b.url == acceptPrivacyAction);

var _showing = false;

/// Fetches the news and pops up the new ones one at a time. Started next to
/// every KRÉTA refresh, so one started while popups are open does nothing.
Future<void> showNewNews() async {
  if (_showing) return;
  // a refresh in the background has nowhere to show them, the next one will
  final lifecycle = WidgetsBinding.instance.lifecycleState;
  if ((lifecycle != null && lifecycle != AppLifecycleState.resumed) ||
      navigatorKey.currentContext == null) {
    return;
  }
  _showing = true;
  try {
    final news = await refreshNews();
    if (news == null) return;
    final seen = seenNews();
    final toShow = newsToShow(
      news,
      seen,
      initData.packageInfo.version,
      privacyAcceptedAt: privacyAcceptedAt(),
    );
    // Marked before showing so a closed app does not show them again. On the
    // first fetch the news from before then count as seen.
    await markNewsSeen([
      ...toShow,
      if (seen == null) ...news.where((n) => n.version == null),
    ]);
    for (final item in toShow) {
      final context = navigatorKey.currentContext;
      if (context == null || !context.mounted) return;
      await showNewsPopup(context, initData, item);
    }
  } finally {
    _showing = false;
  }
}
