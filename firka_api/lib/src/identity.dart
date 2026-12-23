import 'dart:convert';

/// Something a backend sends that is cached. [uid] is the backend's own id
/// in whatever format it uses; [id] is the number the cache key is made of.
abstract class Identifiable {
  String get uid;

  /// The cache key is built from it, so it must never change for the same
  /// entity
  int get id;
}

/// 64-bit FNV-1a of [uid], without the sign bit. Unlike [String.hashCode] it
/// is the same across runs, platforms and Dart versions, so new backends
/// should get their ids from it.
int stableIdOf(String uid) {
  var hash = 0xcbf29ce484222325;
  for (final byte in utf8.encode(uid)) {
    hash ^= byte;
    hash *= 0x100000001b3;
  }
  return hash & 0x7FFFFFFFFFFFFFFF;
}

class EntityRef implements Identifiable {
  @override
  final String uid;

  /// Only passed to keep the keys of rows cached before; see [stableIdOf]
  @override
  final int id;

  final String name;

  EntityRef(this.uid, {int? id, this.name = ''}) : id = id ?? stableIdOf(uid);

  Map<String, dynamic> toJson() => {'uid': uid, 'id': id, 'name': name};

  factory EntityRef.fromJson(Map<String, dynamic> json) => EntityRef(
    json['uid'] as String,
    id: json['id'] as int,
    name: json['name'] as String? ?? '',
  );

  @override
  String toString() => 'EntityRef(uid: "$uid", id: $id, name: "$name")';
}
