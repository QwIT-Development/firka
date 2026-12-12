import 'package:firka/api/news_api.dart';
import 'package:firka/core/news.dart';
import 'package:flutter_test/flutter_test.dart';

NewsItem _news(int id, {String? version}) => NewsItem(
  id: id,
  title: 'hír $id',
  html: '<p>szia</p>',
  version: version,
  buttons: const [],
  createdAt: DateTime(2026, 12, id),
);

void main() {
  // newest first, like the api sends them
  final news = [
    _news(4, version: '1.4.0'),
    _news(3),
    _news(2, version: '1.3.0'),
    _news(1),
  ];

  test('an update note matches its version and ci builds of it', () {
    expect(isForVersion('1.3.0', '1.3.0'), isTrue);
    expect(isForVersion('1.3.0', '1.3.0-abc1234'), isTrue);
    expect(isForVersion('1.3.0', '1.3.01'), isFalse);
    expect(isForVersion('1.3.0', '1.4.0'), isFalse);
  });

  test('shows the update note first, then unseen news oldest first', () {
    final shown = newsToShow(news, {}, '1.3.0-abc1234');
    expect(shown.map((n) => n.id), [2, 1, 3]);
  });

  test('never shows news twice', () {
    final shown = newsToShow(news, {1, 2}, '1.3.0');
    expect(shown.map((n) => n.id), [3]);
  });

  test('a first fetch shows only the update note', () {
    final shown = newsToShow(news, null, '1.4.0');
    expect(shown.map((n) => n.id), [4]);
  });

  test('a news item round trips through the offline cache', () {
    final item = NewsItem(
      id: 7,
      title: 'Új verzió',
      html: '<p><img src="https://firka.app/a.png" /></p>',
      version: '1.3.0',
      buttons: const [
        NewsButton('Megnézem', '/themes', primary: true),
        NewsButton('Később', '', primary: false, sameRow: true),
      ],
      createdAt: DateTime(2026, 12, 8, 10),
    );
    final back = NewsItem.fromJson(item.toJson());
    expect(back.id, 7);
    expect(back.version, '1.3.0');
    expect(back.createdAt, item.createdAt);
    expect(back.buttons.map((b) => (b.label, b.url, b.primary, b.sameRow)), [
      ('Megnézem', '/themes', true, false),
      ('Később', '', false, true),
    ]);
  });

  test('a privacy news does not pop up when accepted after it came out', () {
    final privacy = NewsItem(
      id: 9,
      title: 'adatvédelem',
      html: '<p>új</p>',
      version: null,
      buttons: const [
        NewsButton('Elfogadom', acceptPrivacyAction, primary: true),
      ],
      createdAt: DateTime(2026, 12, 12, 10),
    );
    expect(newsToShow([privacy], {}, '1.3.0'), [privacy]);
    expect(
      newsToShow(
        [privacy],
        {},
        '1.3.0',
        privacyAcceptedAt: DateTime(2026, 12, 12, 9),
      ),
      [privacy],
    );
    expect(
      newsToShow(
        [privacy],
        {},
        '1.3.0',
        privacyAcceptedAt: DateTime(2026, 12, 12, 11),
      ),
      isEmpty,
    );
  });

  test('only the newest of several privacy news pops up', () {
    NewsItem privacy(int id, int day) => NewsItem(
      id: id,
      title: 'adatvédelem $id',
      html: '<p>új</p>',
      version: null,
      buttons: const [
        NewsButton('Elfogadom', acceptPrivacyAction, primary: true),
      ],
      createdAt: DateTime(2026, 12, day),
    );
    final older = privacy(10, 1);
    final newer = privacy(11, 5);
    final other = _news(3);
    expect(newsToShow([newer, other, older], {}, '1.3.0'), [other, newer]);
  });
}
