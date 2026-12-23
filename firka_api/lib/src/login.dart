import 'session.dart';

/// Login in a webview that ends on a redirect page.
abstract class WebLogin {
  /// [username] and [institution] are set when an existing account logs in
  /// again
  Uri startUrl({String? username, String? institution});

  /// The page the webview stops at and hands to [complete]
  bool isRedirect(Uri uri);

  Future<BackendSession> complete(Uri redirect);
}

abstract class PasswordLogin {
  Future<BackendSession> login(String username, String password);
}
