import 'dart:io';

import 'package:firka/core/feedback_report.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('redactSecrets', () {
    test('removes tokens, codes and e-mail addresses', () {
      const text =
          'Authorization: Bearer abc.def-123_456\n'
          'jwt eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxMjM0NTY3ODkwIn0.sig\n'
          'GET /cb?code=SECRET123&state=ok\n'
          'user diak@example.com wrote';
      final out = redactSecrets(text);
      expect(out, isNot(contains('abc.def-123_456')));
      expect(out, isNot(contains('eyJhbGciOiJIUzI1NiJ9')));
      expect(out, isNot(contains('SECRET123')));
      expect(out, isNot(contains('diak@example.com')));
      expect(out, contains('state=ok'));
    });

    test('leaves ordinary log lines alone', () {
      const line = '[2026-11-30 13:00:00.000] [Firka] [INFO] Home loaded';
      expect(redactSecrets(line), line);
    });
  });

  group('collectFeedbackLogs', () {
    late Directory dir;

    setUp(() => dir = Directory.systemTemp.createTempSync('firka_logs_'));
    tearDown(() => dir.deleteSync(recursive: true));

    test('joins the log files oldest first and skips other files', () async {
      File('${dir.path}/2026_11_28.log').writeAsStringSync('old line');
      File('${dir.path}/2026_11_30.log').writeAsStringSync('new line');
      File('${dir.path}/default.isar').writeAsStringSync('database');

      final logs = await collectFeedbackLogs(dir);

      expect(logs.indexOf('old line'), lessThan(logs.indexOf('new line')));
      expect(logs, contains('--- 2026_11_30.log ---'));
      expect(logs, isNot(contains('database')));
    });

    test('keeps only the newest part of a long log', () async {
      final long = List.generate(20000, (i) => 'line $i').join('\n');
      File('${dir.path}/2026_11_30.log').writeAsStringSync(long);

      final logs = await collectFeedbackLogs(dir);

      expect(logs.length, lessThanOrEqualTo(feedbackLogLimit));
      expect(logs, contains('line 19999'));
      expect(logs, isNot(contains('line 0\n')));
    });

    test('puts the reported error on top, without secrets', () async {
      File('${dir.path}/2026_11_30.log').writeAsStringSync('a line');

      final logs = await collectFeedbackLogs(
        dir,
        error: 'Failed for diak@example.com',
      );

      expect(logs, startsWith('Hibaüzenet:\nFailed for [redacted]'));
      expect(logs, contains('a line'));
    });
  });
}
