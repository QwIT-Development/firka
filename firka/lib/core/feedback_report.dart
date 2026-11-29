import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// characters of log that are sent, the newest ones. the api keeps up to 150 000
const feedbackLogLimit = 100000;

final _logFile = RegExp(r'^\d{4}_\d{2}_\d{2}\.log$');

/// things that look like a secret, in case one ever ends up in a log line
final _secrets = <RegExp>[
  RegExp(r'Bearer\s+[A-Za-z0-9._~+/=-]+', caseSensitive: false),
  RegExp(r'eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}(\.[A-Za-z0-9_-]*)?'),
  RegExp(r'[\w.+-]+@[\w-]+(\.[\w-]+)+'),
];
final _urlSecret = RegExp(
  r'([?&](?:code|access_token|refresh_token|id_token)=)[^&\s"]+',
);

String redactSecrets(String text) {
  var out = text.replaceAllMapped(_urlSecret, (m) => '${m[1]}[redacted]');
  for (final pattern in _secrets) {
    out = out.replaceAll(pattern, '[redacted]');
  }
  return out;
}

/// the newest log lines of the app, oldest first, with anything secret removed.
/// [error] is the error the person is reporting, it goes on top.
Future<String> collectFeedbackLogs(Directory appDir, {String? error}) async {
  final files =
      appDir
          .listSync()
          .whereType<File>()
          .where((file) => _logFile.hasMatch(p.basename(file.path)))
          .toList()
        ..sort((a, b) => p.basename(b.path).compareTo(p.basename(a.path)));

  final parts = <String>[];
  var size = 0;
  for (final file in files) {
    if (size >= feedbackLogLimit) break;
    final text = utf8.decode(await file.readAsBytes(), allowMalformed: true);
    parts.insert(0, '--- ${p.basename(file.path)} ---\n$text');
    size += text.length;
  }

  var logs = redactSecrets(parts.join('\n'));
  if (logs.length > feedbackLogLimit) {
    logs = logs.substring(logs.length - feedbackLogLimit);
  }
  return error == null ? logs : 'Hibaüzenet:\n${redactSecrets(error)}\n\n$logs';
}
