import 'package:dio/dio.dart';

import 'package:firka/app/app_state.dart';

const _base = 'https://api.firka.app/v1';

Options _options(String? writeKey) => Options(
  contentType: Headers.jsonContentType,
  receiveTimeout: const Duration(seconds: 10),
  sendTimeout: const Duration(seconds: 10),
  headers: writeKey == null ? null : {'X-Theme-Key': writeKey},
);

/// the owner's own copy, by vault. null when nothing is stored yet.
Future<({String code, String name, String shareId, String? selected})?>
fetchTheme(String vault) async {
  try {
    final res = await dio.get(
      '$_base/theme-sync/$vault',
      options: _options(null),
    );
    final data = res.data as Map<String, dynamic>;
    return (
      code: (data['code'] as String?) ?? '',
      name: (data['name'] as String?) ?? '',
      shareId: (data['share_id'] as String?) ?? '',
      selected: data['selected'] as String?,
    );
  } on DioException catch (e) {
    if (e.response?.statusCode == 404) return null;
    rethrow;
  }
}

/// what a share link points at right now. null when the link is dead.
Future<({String code, String name})?> fetchSharedTheme(String shareId) async {
  try {
    final res = await dio.get(
      '$_base/theme-share/$shareId',
      options: _options(null),
    );
    final data = res.data as Map<String, dynamic>;
    return (
      code: data['code'] as String,
      name: (data['name'] as String?) ?? '',
    );
  } on DioException catch (e) {
    if (e.response?.statusCode == 404) return null;
    rethrow;
  }
}

/// stores the theme under the vault. the write key claims the vault on the
/// first push and proves ownership on every later one.
Future<void> pushTheme(
  String vault, {
  required String writeKey,
  required String code,
  required String name,
}) async {
  await dio.put(
    '$_base/theme-sync/$vault',
    data: {'code': code, 'name': name},
    options: _options(writeKey),
  );
}

/// Switches the account to a built-in or a shared theme, the own one stays
/// stored for when it is picked again.
Future<void> pushSelected(
  String vault, {
  required String writeKey,
  required String selected,
}) async {
  await dio.put(
    '$_base/theme-sync/$vault/selected',
    data: {'selected': selected},
    options: _options(writeKey),
  );
}

/// publishes the theme and returns its public, read-only share id
Future<String> shareTheme(String vault, {required String writeKey}) async {
  final res = await dio.post(
    '$_base/theme-sync/$vault/share',
    options: _options(writeKey),
  );
  return (res.data as Map<String, dynamic>)['share_id'] as String;
}
