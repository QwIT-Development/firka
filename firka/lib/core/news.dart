import 'dart:convert';

import 'package:firka/api/news_api.dart';
import 'package:firka/app/app_state.dart';
import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/core/settings/settings_schema.dart';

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
/// update note shows, older news stay in the list.
List<NewsItem> newsToShow(
  List<NewsItem> news,
  Set<int>? seen,
  String appVersion,
) {
  final unseen = news.where((n) => !(seen?.contains(n.id) ?? false));
  return [
    ...unseen.where(
      (n) => n.version != null && isForVersion(n.version!, appVersion),
    ),
    if (seen != null)
      ...unseen.where((n) => n.version == null).toList().reversed,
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
