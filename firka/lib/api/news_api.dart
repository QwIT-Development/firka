import 'package:dio/dio.dart';

import 'package:firka/app/app_state.dart';

const _url = 'https://api.firka.app/v1/news';

/// Button links that do something in the app instead of opening a page
const acceptPrivacyAction = '/accept-privacy';
const logoutAction = '/logout';

class NewsButton {
  final String label;

  /// An https link or an app route like `/themes`. Empty only closes.
  final String url;
  final bool primary;

  /// Sits next to the previous button instead of below it.
  final bool sameRow;

  const NewsButton(
    this.label,
    this.url, {
    required this.primary,
    this.sameRow = false,
  });

  factory NewsButton.fromJson(Map<String, dynamic> json) => NewsButton(
    json['label'] as String,
    (json['url'] as String?) ?? '',
    primary: json['style'] != 'secondary',
    sameRow: json['same_row'] == true,
  );

  Map<String, dynamic> toJson() => {
    'label': label,
    'url': url,
    'style': primary ? 'primary' : 'secondary',
    'same_row': sameRow,
  };
}

/// One piece of news from services.firka.app. With a [version] it is the
/// update note of that app version.
class NewsItem {
  final int id;
  final String title;

  /// The markdown body, rendered on the server.
  final String html;
  final String? version;
  final List<NewsButton> buttons;
  final DateTime createdAt;

  const NewsItem({
    required this.id,
    required this.title,
    required this.html,
    required this.version,
    required this.buttons,
    required this.createdAt,
  });

  factory NewsItem.fromJson(Map<String, dynamic> json) => NewsItem(
    id: json['id'] as int,
    title: json['title'] as String,
    html: json['html'] as String,
    version: json['version'] as String?,
    buttons: [
      for (final b in (json['buttons'] as List? ?? const []))
        NewsButton.fromJson(b as Map<String, dynamic>),
    ],
    createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'html': html,
    'version': version,
    'buttons': [for (final b in buttons) b.toJson()],
    'created_at': createdAt.toUtc().toIso8601String(),
  };
}

/// The published news, newest first.
Future<List<NewsItem>> fetchNews() async {
  final res = await dio.get(
    _url,
    options: Options(receiveTimeout: const Duration(seconds: 10)),
  );
  return [
    for (final n in res.data as List)
      NewsItem.fromJson(n as Map<String, dynamic>),
  ];
}
