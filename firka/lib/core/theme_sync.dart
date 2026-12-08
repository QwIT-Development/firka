import 'dart:convert';
import 'package:firka_common/core/settings/settings_repository.dart';

import 'package:firka_common/data/isar_writes.dart';
import 'package:crypto/crypto.dart';
import 'package:isar_community/isar.dart';

import 'package:firka/api/theme_sync_api.dart' as api;
import 'package:firka/app/app_state.dart';
import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/core/settings/settings_schema.dart';
import 'package:firka/core/theme_palette.dart';
import 'package:firka/ui/phone/screens/themes/builtin_theme_id.dart';
import 'package:firka/ui/phone/screens/themes/user_theme.dart';
import 'package:firka_common/data/database.dart';
import 'package:kreta_student/data/models/token_model.dart';
import 'package:firka_common/data/models/user_theme_model.dart';
import 'package:firka_common/ui/theme/theme_binary_format.dart';

/// Identifies the account's row. Baked into the app so the vault can't be
/// worked out from a student's institute code and id alone.
const _vaultSalt = 'firka-theme-sync-2026';

/// a different secret for the write key, so seeing a vault never tells
/// anyone what it takes to change what is in it
const _writeSalt = 'firka-theme-write-2026';

/// The account's row id. The only thing that leaves the device is this hash,
/// never the institute code or the student id behind it. Both survive a token
/// refresh, so the vault stays the same for the life of the account.
String computeVault(TokenModel token) => sha256
    .convert(utf8.encode('$_vaultSalt:${token.iss}:${token.studentId}'))
    .toString();

/// Proves to the server that this client owns the vault. The server only
/// ever stores a hash of it, and it never goes into a share link.
String computeWriteKey(TokenModel token) => Hmac(
  sha256,
  utf8.encode(_writeSalt),
).convert(utf8.encode('${token.iss}:${token.studentId}')).toString();

/// the local id of the theme mirroring the account's vault
String syncedThemeId(String vault) => 'sync-${vault.substring(0, 24)}';

/// What the server holds as the account's pick: a built-in theme id, a
/// `shared-` share id, or empty for the own theme in the vault. Kept so a
/// switch is only sent once.
String? _lastSelection;

/// Set while the account's pick is being applied here, so the settings it
/// changes on the way are not sent back as a new pick.
var _applyingRemote = false;

/// Pulls this account's theme down and switches to the one the account has
/// on, so every device it is logged in on shows the same theme. Quietly does
/// nothing while nobody is logged in or the network is down.
Future<void> syncThemeFromServer(SettingsRepository settings) async {
  try {
    final token = settings.getSelectedToken();
    if (token == null) return;
    // Turned off, this device keeps its own theme
    if (!settings.get(SettingsRegistry.syncAccountTheme)) return;

    final vault = computeVault(token);
    final remote = await api.fetchTheme(vault);
    if (remote == null) return;
    _lastSelection = remote.selected ?? '';

    final own = remote.code.isEmpty
        ? null
        : await _storeOwnTheme(vault, remote);

    final selected = remote.selected;
    _applyingRemote = true;
    try {
      if (selected == null) {
        if (own != null) await _wear(settings, own);
      } else if (isBuiltinThemeId(selected)) {
        await _wearBuiltin(settings, selected);
      } else if (selected.startsWith('shared-')) {
        final shared = await _storeSharedTheme(selected.substring(7));
        if (shared != null) await _wear(settings, shared);
      }
    } finally {
      _applyingRemote = false;
    }
  } catch (e) {
    _applyingRemote = false;
    logger.warning('[ThemeSync] fetch failed: $e');
  }
}

/// The vault's own theme as a local one, reusing the copy already here.
Future<UserThemeModel> _storeOwnTheme(
  String vault,
  ({String code, String name, String shareId, String? selected}) remote,
) async {
  final local = await isarInit.userThemeModels.where().findAll();

  // the server's copy is usually a theme of ours pushed from another
  // device, so match on the colors before making a second one
  final stored =
      local.where((t) => t.code == remote.code).firstOrNull ??
      local.where((t) => t.themeId == syncedThemeId(vault)).firstOrNull;

  if (stored != null &&
      stored.code == remote.code &&
      stored.shareId == remote.shareId) {
    return stored;
  }

  final model = (stored ?? UserThemeModel())
    ..themeId = stored?.themeId ?? syncedThemeId(vault)
    ..name = remote.name.isNotEmpty ? remote.name : (stored?.name ?? 'Firka')
    ..origin = stored?.origin ?? 'own'
    ..code = remote.code
    ..shareId = remote.shareId
    ..swatchArgb = _swatchOf(remote.code) ?? stored?.swatchArgb ?? const [];

  await isarWrite(
    () => isarInit.writeTxn(() => isarInit.userThemeModels.putByThemeId(model)),
  );

  // applying the code makes the app save the theme, which would otherwise
  // push this very theme straight back up
  _lastPushed = '${remote.code}:${model.name}';
  return model;
}

/// Someone else's theme the account has on, imported like from a link when
/// this device does not have it yet. Null when the link is dead.
Future<UserThemeModel?> _storeSharedTheme(String shareId) async {
  final local = await isarInit.userThemeModels.where().findAll();
  final stored = local
      .where((t) => t.origin == 'downloaded' && t.shareId == shareId)
      .firstOrNull;
  if (stored != null) return stored;

  final remote = await api.fetchSharedTheme(shareId);
  if (remote == null) return null;

  final model = UserThemeModel()
    ..themeId = 'shared-$shareId'
    ..name = remote.name.isNotEmpty ? remote.name : 'Firka'
    ..origin = 'downloaded'
    ..code = remote.code
    ..shareId = shareId
    ..swatchArgb = _swatchOf(remote.code) ?? const [];
  await isarWrite(
    () => isarInit.writeTxn(() => isarInit.userThemeModels.putByThemeId(model)),
  );
  return model;
}

Future<void> _wear(SettingsRepository settings, UserThemeModel theme) async {
  if (settings.get(SettingsRegistry.selectedThemeId) == theme.themeId &&
      captureThemeCode(settings) == theme.code) {
    return;
  }
  await settings.setSilently(SettingsRegistry.selectedThemeId, theme.themeId);
  await applyThemeCode(settings, theme.code);
}

Future<void> _wearBuiltin(SettingsRepository settings, String id) async {
  if (settings.get(SettingsRegistry.selectedThemeId) == id) return;
  final (coreId, gradeId) = parseBuiltinThemeId(id);
  await settings.setSilently(SettingsRegistry.selectedCoreThemeId, coreId);
  await settings.setSilently(SettingsRegistry.selectedGradeThemeId, gradeId);
  // The last one is not silent, it repaints the app in the new theme
  await settings.set(
    SettingsRegistry.selectedThemeId,
    composeBuiltinThemeId(coreId, gradeId),
  );
}

/// Tells the server which theme this device just switched to, so the
/// account's other devices follow. The own theme goes up as its colors.
Future<void> pushThemeSelection(SettingsRepository settings) async {
  if (_applyingRemote) return;
  if (!settings.get(SettingsRegistry.syncAccountTheme)) return;
  try {
    final token = settings.getSelectedToken();
    if (token == null) return;

    final id = settings.get(SettingsRegistry.selectedThemeId);
    final String selection;
    if (isBuiltinThemeId(id)) {
      selection = normalizeSelectedThemeId(id);
    } else {
      final stored = await isarInit.userThemeModels.getByThemeId(id);
      if (stored == null) return;
      if (stored.origin != 'downloaded') {
        // Pushing the own theme also makes it the account's pick again
        await _push(
          settings,
          stored,
          captureThemeCode(settings),
          force: _lastSelection != '',
        );
        return;
      }
      if (stored.shareId.isEmpty) return;
      selection = 'shared-${stored.shareId}';
    }

    if (selection == _lastSelection) return;
    await api.pushSelected(
      computeVault(token),
      writeKey: computeWriteKey(token),
      selected: selection,
    );
    _lastSelection = selection;
  } catch (e) {
    logger.warning('[ThemeSync] selection push failed: $e');
  }
}

/// Re-reads every theme imported from a share link. The owner of a shared
/// theme keeps editing it, so these follow along on their own.
Future<void> refreshSharedThemes(SettingsRepository settings) async {
  try {
    final local = await isarInit.userThemeModels.where().findAll();
    final followed = local.where(
      (t) => t.origin == 'downloaded' && t.shareId.isNotEmpty,
    );

    final selected = settings.get(SettingsRegistry.selectedThemeId);
    var changedSelected = false;

    for (final theme in followed) {
      final remote = await api.fetchSharedTheme(theme.shareId);
      // a dead link keeps the copy that was imported, rather than losing it
      if (remote == null || remote.code == theme.code) continue;

      theme.code = remote.code;
      theme.swatchArgb = _swatchOf(remote.code) ?? theme.swatchArgb;
      await isarWrite(
        () => isarInit.writeTxn(
          () => isarInit.userThemeModels.putByThemeId(theme),
        ),
      );
      if (theme.themeId == selected) changedSelected = true;
    }

    // repaint right away when the theme being worn is the one that moved
    if (changedSelected) {
      final theme = await isarInit.userThemeModels.getByThemeId(selected);
      if (theme != null) await applyThemeCode(settings, theme.code);
    }
  } catch (e) {
    logger.warning('[ThemeSync] shared refresh failed: $e');
  }
}

/// what the server was last told, so dragging a colour slider and pulling a
/// theme back down don't each cost a request that changes nothing
String? _lastPushed;

/// Pushes the selected theme up. A shared theme is pushed like any other —
/// that is how everyone following the link sees the edit.
Future<void> pushThemeToServer(SettingsRepository settings) async {
  if (!settings.get(SettingsRegistry.syncAccountTheme)) return;
  final id = settings.get(SettingsRegistry.selectedThemeId);
  if (isBuiltinThemeId(id)) return;

  final stored = await isarInit.userThemeModels.getByThemeId(id);
  // someone else's theme is theirs to change, we only follow it
  if (stored == null || stored.origin == 'downloaded') return;

  await _push(settings, stored, captureThemeCode(settings));
}

/// publishes [theme] and returns the share id to put in the link, or an
/// empty string when it couldn't be published. The theme stays editable:
/// later edits reach everyone holding the link on their own.
Future<String> publishTheme(
  SettingsRepository settings,
  UserTheme theme,
) async {
  try {
    final token = settings.getSelectedToken();
    if (token == null || theme.isBuiltin) return '';

    final stored = await isarInit.userThemeModels.getByThemeId(theme.id);
    if (stored == null) return '';

    // the link has to point at the colours it was made from
    await _push(settings, stored, theme.code, force: true);

    final shareId = await api.shareTheme(
      computeVault(token),
      writeKey: computeWriteKey(token),
    );

    stored.shareId = shareId;
    await isarWrite(
      () => isarInit.writeTxn(
        () => isarInit.userThemeModels.putByThemeId(stored),
      ),
    );
    return shareId;
  } catch (e) {
    logger.warning('[ThemeSync] publish failed: $e');
    return '';
  }
}

Future<void> _push(
  SettingsRepository settings,
  UserThemeModel stored,
  String code, {
  bool force = false,
}) async {
  try {
    final token = settings.getSelectedToken();
    if (token == null) return;

    final sent = '$code:${stored.name}';
    if (!force && sent == _lastPushed) return;

    await api.pushTheme(
      computeVault(token),
      writeKey: computeWriteKey(token),
      code: code,
      name: stored.name,
    );
    _lastPushed = sent;
    // The server makes a pushed own theme the account's pick
    _lastSelection = '';
  } catch (e) {
    logger.warning('[ThemeSync] push failed: $e');
  }
}

List<int>? _swatchOf(String code) {
  final data = code.tryDecodeThemeData();
  if (data == null) return null;
  return [
    data.lightSlot(ThemeColorSlot.accent).toARGB32(),
    data.lightSlot(ThemeColorSlot.textPrimary).toARGB32(),
    data.lightSlot(ThemeColorSlot.background).toARGB32(),
  ];
}
