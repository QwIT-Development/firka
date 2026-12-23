/// The session can't be refreshed any more, the user has to log in again.
class SessionExpiredException implements Exception {
  @override
  String toString() => 'SessionExpiredException';
}

/// The backend refused the access token of a data request.
class UnauthorizedException implements Exception {
  @override
  String toString() => 'UnauthorizedException';
}
