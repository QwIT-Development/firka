import 'dart:async';

/// Serializes every Isar write in the app.
///
/// Isar throws if a sync write transaction is opened while an async one is
/// still in flight. The cache paths cannot simply become async to resolve
/// that: only the `*Sync` puts take `saveLinks`, so an async `putAll` stores
/// rows with empty IsarLinks and the cache reads back empty. The async
/// writers queue behind the sync ones here instead.
///
/// Sync writes that run inside a synchronous stretch of code (the DTO to
/// cache-model conversion, which creates missing subject rows) are covered by
/// wrapping that whole stretch, since it has no await points of its own.
Future<T> isarWrite<T>(FutureOr<T> Function() action) {
  final completer = Completer<T>();
  _tail = _tail.then((_) async {
    try {
      completer.complete(await action());
    } catch (ex, st) {
      completer.completeError(ex, st);
    }
  });
  return completer.future;
}

Future<void> _tail = Future.value();
