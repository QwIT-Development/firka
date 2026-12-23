import 'session.dart';

/// A school system the user picks on the login screen. Accounts are on a
/// leaf: a platform without [subs], or one of its [subs].
class LoginPlatform {
  /// `<platform>` or, for a sub-platform, `<platform>/<sub>`
  final String id;

  /// Already translated
  final String name;

  /// Path of an image file
  final String? icon;
  final List<LoginPlatform> subs;

  const LoginPlatform({
    required this.id,
    required this.name,
    this.icon,
    this.subs = const [],
  });
}

/// Login in a webview that ends on a redirect page. [platform] is the leaf
/// the user picked.
abstract class WebLogin {
  /// [username] and [institution] are set when an existing account logs in
  /// again
  Future<Uri> startUrl(
    String platform, {
    String? username,
    String? institution,
  });

  /// The page the webview stops at and hands to [complete]
  Future<bool> isRedirect(Uri uri);

  Future<BackendSession> complete(String platform, Uri redirect);
}

abstract class PasswordLogin {
  Future<BackendSession> login(
    String platform,
    String username,
    String password,
  );
}
