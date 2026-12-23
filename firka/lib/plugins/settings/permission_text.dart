import 'package:firka/l10n/app_localizations.dart';

/// The title and the one-line explanation of a [permission] as written in a
/// manifest, including the parameterised `data.*` and `share.*` forms.
/// Unknown ones are shown as they are, so a newer permission is never blank.
(String, String) permissionText(AppLocalizations l10n, String permission) {
  final text = switch (permission) {
    'backend.provide' => (
      l10n.pl_perm_backend_provide,
      l10n.pl_perm_backend_provide_desc,
    ),
    'net.http' => (l10n.pl_perm_net_http, l10n.pl_perm_net_http_desc),
    'notifications.post' => (
      l10n.pl_perm_notifications_post,
      l10n.pl_perm_notifications_post_desc,
    ),
    'hook.app-start' => (
      l10n.pl_perm_hook_app_start,
      l10n.pl_perm_hook_app_start_desc,
    ),
    'hook.app-lifecycle' => (
      l10n.pl_perm_hook_app_lifecycle,
      l10n.pl_perm_hook_app_lifecycle_desc,
    ),
    'hook.notification-check' => (
      l10n.pl_perm_hook_notification_check,
      l10n.pl_perm_hook_notification_check_desc,
    ),
    'hook.data-synced' => (
      l10n.pl_perm_hook_data_synced,
      l10n.pl_perm_hook_data_synced_desc,
    ),
    'hook.account' => (
      l10n.pl_perm_hook_account,
      l10n.pl_perm_hook_account_desc,
    ),
    'ui.screen' => (l10n.pl_perm_ui_screen, l10n.pl_perm_ui_screen_desc),
    'ui.home-card' => (
      l10n.pl_perm_ui_home_card,
      l10n.pl_perm_ui_home_card_desc,
    ),
    'ui.sheet' => (l10n.pl_perm_ui_sheet, l10n.pl_perm_ui_sheet_desc),
    'ui.toast' => (l10n.pl_perm_ui_toast, l10n.pl_perm_ui_toast_desc),
    'ui.canvas' => (l10n.pl_perm_ui_canvas, l10n.pl_perm_ui_canvas_desc),
    'accounts.read' => (
      l10n.pl_perm_accounts_read,
      l10n.pl_perm_accounts_read_desc,
    ),
    _ => _parameterised(l10n, permission),
  };
  return text ?? (permission, permission);
}

(String, String)? _parameterised(AppLocalizations l10n, String permission) {
  final data = RegExp(
    r'^data\.(read|write)\.([a-z-]+)$',
  ).firstMatch(permission);
  if (data != null) {
    final kind = _kindLabel(l10n, data[2]!);
    return data[1] == 'read'
        ? (l10n.pl_perm_data_read(kind), l10n.pl_perm_data_read_desc(kind))
        : (l10n.pl_perm_data_write(kind), l10n.pl_perm_data_write_desc(kind));
  }
  final share = RegExp(
    r'^share\.(read|write):([^/]+)/([^/]+)$',
  ).firstMatch(permission);
  if (share != null) {
    final owner = share[2]!;
    final collection = share[3]!;
    return share[1] == 'read'
        ? (
            l10n.pl_perm_share_read(owner, collection),
            l10n.pl_perm_share_read_desc(owner, collection),
          )
        : (
            l10n.pl_perm_share_write(owner, collection),
            l10n.pl_perm_share_write_desc(owner, collection),
          );
  }
  return null;
}

String _kindLabel(AppLocalizations l10n, String kind) => switch (kind) {
  'student' => l10n.pl_kind_student,
  'class-groups' => l10n.pl_kind_class_groups,
  'grades' => l10n.pl_kind_grades,
  'lessons' => l10n.pl_kind_lessons,
  'homework' => l10n.pl_kind_homework,
  'tests' => l10n.pl_kind_tests,
  'omissions' => l10n.pl_kind_omissions,
  'messages' => l10n.pl_kind_messages,
  'subjects' => l10n.pl_kind_subjects,
  'class-averages' => l10n.pl_kind_class_averages,
  _ => kind,
};

/// A manifest category in words
String pluginCategoryLabel(AppLocalizations l10n, String category) =>
    switch (category) {
      'platform' => l10n.pl_cat_platform,
      'feature' => l10n.pl_cat_feature,
      'integration' => l10n.pl_cat_integration,
      'appearance' => l10n.pl_cat_appearance,
      'tool' => l10n.pl_cat_tool,
      _ => category,
    };
