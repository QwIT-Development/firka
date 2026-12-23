import 'backend.dart';

class BackendRegistry {
  final List<SchoolBackend> all;

  BackendRegistry(this.all);

  SchoolBackend get defaultBackend => all.first;

  SchoolBackend byId(String id) => all.firstWhere(
    (b) => b.id == id,
    orElse: () => throw StateError('Unknown backend: $id'),
  );
}
