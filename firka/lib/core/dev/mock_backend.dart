import "package:firka/core/settings/settings_repository.dart";
import "package:firka/core/settings/settings_schema.dart";

class MockBackend {
  /// The address every backend request goes to instead, when the mock is on
  static String? get base {
    if (!Settings.mockBackendEnabled.value) return null;
    final url = Settings.mockBackendUrl.value;
    return url.isEmpty ? null : url;
  }

  static String rewrite(String url) {
    if (!Settings.mockBackendEnabled.value) return url;

    final mockBase = Settings.mockBackendUrl.value;
    if (mockBase.isEmpty) return url;

    final mockUri = Uri.parse(mockBase);
    final uri = Uri.parse(url);

    return uri
        .replace(
          scheme: mockUri.scheme,
          host: mockUri.host,
          port: mockUri.hasPort ? mockUri.port : null,
        )
        .toString();
  }
}
