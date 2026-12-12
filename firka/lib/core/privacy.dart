import 'package:dio/dio.dart';

import 'package:firka/app/app_state.dart';
import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/core/settings/settings_schema.dart';

/// The effective date of the privacy policy on the website, made when the
/// site is built
const _versionUrl = 'https://firka.app/privacy-version.json';

/// When the user last accepted the privacy policy, by logging in or with the
/// accept button of a news popup.
DateTime? privacyAcceptedAt() =>
    DateTime.tryParse(Settings.privacyAcceptedAt.value);

Future<void> acceptPrivacyPolicy() =>
    Settings.privacyAcceptedAt.set(DateTime.now().toIso8601String());

/// The effective date of the current policy, or the last one seen when the
/// website can't be reached. Null if it was never fetched.
Future<DateTime?> currentPrivacyVersion() async {
  try {
    final res = await dio.get(
      _versionUrl,
      options: Options(receiveTimeout: const Duration(seconds: 10)),
    );
    final version = (res.data as Map)['version'] as String;
    if (DateTime.tryParse(version) != null) {
      await Settings.privacyVersion.set(version);
    }
  } catch (e) {
    logger.fine('[Privacy] could not fetch the policy version: $e');
  }
  return DateTime.tryParse(Settings.privacyVersion.value);
}

/// Whether the user accepted the policy since it last changed.
Future<bool> privacyPolicyAccepted() async {
  final accepted = privacyAcceptedAt();
  if (accepted == null) return false;
  final version = await currentPrivacyVersion();
  return version != null && !accepted.isBefore(version);
}
