import 'backend.dart';

class BackendRegistry {
  final List<SchoolBackend> all;

  BackendRegistry(this.all);

  /// Null when no running plugin provides it
  SchoolBackend? find(String id) => all.where((b) => b.id == id).firstOrNull;

  SchoolBackend byId(String id) =>
      find(id) ?? (throw StateError('Unknown backend: $id'));

  /// The backend accounts on the [platform] leaf log in with
  SchoolBackend forPlatform(String platform) => all.firstWhere(
    (b) => b.platforms.any(
      (p) => p.id == platform || p.subs.any((s) => s.id == platform),
    ),
    orElse: () => throw StateError('No backend for platform $platform'),
  );
}
