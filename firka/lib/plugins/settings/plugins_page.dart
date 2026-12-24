import 'package:firka/app/app_state.dart';
import 'package:firka/l10n/app_localizations.dart';
import 'package:firka/plugins/settings/install_sheet.dart';
import 'package:firka/plugins/settings/permission_row.dart';
import 'package:firka/plugins/settings/permission_text.dart';
import 'package:firka/plugins/settings/plugin_settings_rows.dart';
import 'package:firka/plugins/settings/plugin_toggle.dart';
import 'package:firka/ui/components/firka_button.dart';
import 'package:firka/ui/phone/pages/extras/firka_toast.dart';
import 'package:firka/ui/phone/screens/settings/settings_metrics.dart';
import 'package:firka/ui/phone/screens/settings/settings_toggle.dart';
import 'package:firka/ui/shared/firka_icon.dart';
import 'package:firka/plugins/plugin_manager.dart';
import 'package:firka/plugins/plugin_updater.dart';
import 'package:firka/ui/theme/style.dart';
import 'package:firka_common/ui/components/firka_card.dart';
import 'package:firka_common/ui/shared/back_header.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:majesticons_flutter/majesticons_flutter.dart';

/// Settings → Plugins: every installed plugin, its state and its switches
class PluginsPage extends StatelessWidget {
  const PluginsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final manager = initData.plugins;

    return Scaffold(
      backgroundColor: appStyle.colors.background,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: manager,
          builder: (context, _) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 25, 20, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: settingsItemGap,
              children: [
                BackHeader(l10n.pl_title),
                _CheckUpdatesCard(),
                if (kDebugMode)
                  GestureDetector(
                    onTap: () => _installFromFile(context, l10n),
                    child: FirkaCard(
                      height: settingsItemHeight * settingsScale(context),
                      rounding: settingsItemRounding * settingsScale(context),
                      padding: settingsItemPadding,
                      margin: settingsItemMargin,
                      left: [
                        FirkaIconWidget(
                          FirkaIconType.majesticons,
                          Majesticon.arrowDownCircleSolid,
                          color: appStyle.colors.accent,
                        ),
                        SizedBox(width: 12),
                        Text(
                          l10n.pl_install_file,
                          style: appStyle.fonts.B_16SB.apply(
                            color: appStyle.colors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (manager.plugins.isEmpty)
                  Text(
                    l10n.pl_empty,
                    style: appStyle.fonts.B_16R.apply(
                      color: appStyle.colors.textSecondary,
                    ),
                  ),
                for (final plugin in manager.plugins)
                  GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => PluginDetailPage(plugin.id),
                      ),
                    ),
                    child: _PluginCard(plugin: plugin),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _installFromFile(
    BuildContext context,
    AppLocalizations l10n,
  ) async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['fpk'],
      withData: true,
    );
    final file = picked?.files.single;
    if (file == null || !context.mounted) return;

    final manager = initData.plugins;
    try {
      final info = await manager.preview(file.bytes!);
      if (!context.mounted) return;
      final optional = await showInstallSheet(context, info);
      if (optional == null) return;
      await manager.install(info, optional);
    } catch (e) {
      if (context.mounted) showInfoToast(context, l10n.pl_install_failed('$e'));
    }
  }
}

/// Asks the update index now, whatever the 12 h interval says
class _CheckUpdatesCard extends StatefulWidget {
  @override
  State<_CheckUpdatesCard> createState() => _CheckUpdatesCardState();
}

class _CheckUpdatesCardState extends State<_CheckUpdatesCard> {
  bool _busy = false;

  Future<void> _check() async {
    setState(() => _busy = true);
    final count = await PluginUpdater(initData.plugins).check(force: true);
    if (!mounted) return;
    setState(() => _busy = false);
    final l10n = AppLocalizations.of(context)!;
    showInfoToast(
      context,
      count == 0 ? l10n.pl_up_to_date : l10n.pl_updates_staged(count),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return GestureDetector(
      onTap: _busy ? null : _check,
      child: FirkaCard(
        height: settingsItemHeight * settingsScale(context),
        rounding: settingsItemRounding * settingsScale(context),
        padding: settingsItemPadding,
        margin: settingsItemMargin,
        left: [
          FirkaIconWidget(
            FirkaIconType.majesticons,
            Majesticon.reloadCircleSolid,
            color: appStyle.colors.accent,
          ),
          SizedBox(width: 12),
          Text(
            l10n.pl_check_updates,
            style: appStyle.fonts.B_16SB.apply(
              color: appStyle.colors.textPrimary,
            ),
          ),
          if (_busy) ...[
            SizedBox(width: 12),
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ],
        ],
      ),
    );
  }
}

class _PluginCard extends StatelessWidget {
  final LoadedPlugin plugin;

  const _PluginCard({required this.plugin});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scale = settingsScale(context);
    final state = plugin.state;
    final secondary = appStyle.fonts.B_14R.apply(
      color: appStyle.colors.textSecondary,
    );

    // FirkaCard's left row has no width bound, so a name that has to
    // ellipsize needs its own row
    return FirkaCard.single(
      height: 72 * scale,
      rounding: settingsItemRounding * scale,
      padding: settingsItemPadding,
      margin: settingsItemMargin,
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 2,
              children: [
                Row(
                  spacing: 8,
                  children: [
                    Flexible(
                      child: Text(
                        plugin.info.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: appStyle.fonts.B_16SB.apply(
                          color: appStyle.colors.textPrimary,
                        ),
                      ),
                    ),
                    if (state.builtin)
                      Text(
                        l10n.pl_builtin,
                        style: appStyle.fonts.B_12R.apply(
                          color: appStyle.colors.textTertiary,
                        ),
                      ),
                  ],
                ),
                Text(
                  '${pluginCategoryLabel(l10n, plugin.info.category)} · '
                  '${l10n.pl_version(plugin.info.version)}',
                  style: secondary,
                ),
                if (plugin.error != null)
                  Text(
                    l10n.pl_error,
                    style: secondary.apply(color: appStyle.colors.errorAccent),
                  )
                else if (state.stagedNeedsApproval)
                  Text(
                    l10n.pl_needs_approval,
                    style: secondary.apply(
                      color: appStyle.colors.warningAccent,
                    ),
                  )
                else if (state.stagedVersion != null)
                  Text(l10n.pl_staged(state.stagedVersion!), style: secondary),
              ],
            ),
          ),
          SettingsToggle(
            value: state.enabled,
            scale: scale,
            onChanged: (v) => setPluginEnabled(context, plugin, v),
          ),
        ],
      ),
    );
  }
}

/// One plugin: description, permissions, its own settings and uninstall
class PluginDetailPage extends StatelessWidget {
  final String pluginId;

  const PluginDetailPage(this.pluginId, {super.key});

  @override
  Widget build(BuildContext context) {
    final manager = initData.plugins;

    return Scaffold(
      backgroundColor: appStyle.colors.background,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: manager,
          builder: (context, _) {
            final plugin = manager.byId(pluginId);
            if (plugin == null) {
              // uninstalled while open
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (context.mounted) Navigator.pop(context);
              });
              return SizedBox();
            }
            return _Detail(plugin: plugin);
          },
        ),
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  final LoadedPlugin plugin;

  const _Detail({required this.plugin});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final info = plugin.info;
    final state = plugin.state;
    final secondary = appStyle.fonts.B_14R.apply(
      color: appStyle.colors.textSecondary,
    );
    final manager = initData.plugins;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 25, 20, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          BackHeader(info.name),
          Text(
            '${l10n.pl_version(info.version)} · '
            '${pluginCategoryLabel(l10n, info.category)}'
            '${state.builtin ? ' · ${l10n.pl_builtin}' : ''}',
            style: secondary,
          ),
          if (info.description case final description?) Text(description),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n.pl_enable,
                style: appStyle.fonts.B_16SB.apply(
                  color: appStyle.colors.textPrimary,
                ),
              ),
              SettingsToggle(
                value: state.enabled,
                onChanged: (v) => setPluginEnabled(context, plugin, v),
              ),
            ],
          ),
          if (plugin.error != null)
            Text(
              '${l10n.pl_error}: ${plugin.error}',
              style: secondary.apply(color: appStyle.colors.errorAccent),
            ),
          if (state.stagedVersion != null) ...[
            Text(
              state.stagedNeedsApproval
                  ? l10n.pl_needs_approval
                  : l10n.pl_staged(state.stagedVersion!),
              style: secondary.apply(
                color: state.stagedNeedsApproval
                    ? appStyle.colors.warningAccent
                    : null,
              ),
            ),
            if (state.stagedNeedsApproval)
              GestureDetector(
                onTap: () => _approveUpdate(context, l10n),
                child: FirkaButton(
                  text: l10n.pl_approve,
                  bgColor: appStyle.colors.accent,
                  fontStyle: appStyle.fonts.B_16SB.apply(
                    color: appStyle.colors.buttonSecondaryFill,
                  ),
                ),
              ),
          ],
          _header(l10n.pl_permissions),
          for (final permission in info.optional)
            PermissionRow(
              permission: permission,
              trailing: SettingsToggle(
                value: state.grants.contains(permission),
                onChanged: (v) => manager.setGranted(plugin.id, permission, v),
              ),
            ),
          for (final permission in info.required_)
            PermissionRow(permission: permission),
          if (info.settings.isNotEmpty) ...[
            _header(l10n.pl_settings),
            PluginSettingsRows(pluginId: plugin.id, settings: info.settings),
          ],
          if (!state.builtin) ...[
            SizedBox(height: 12),
            GestureDetector(
              onTap: () => _uninstall(context, l10n),
              child: FirkaButton(
                text: l10n.pl_uninstall,
                bgColor: appStyle.colors.errorAccent,
                fontStyle: appStyle.fonts.B_16SB.apply(
                  color: appStyle.colors.buttonSecondaryFill,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// The staged version asks for permissions the user has not granted yet
  Future<void> _approveUpdate(
    BuildContext context,
    AppLocalizations l10n,
  ) async {
    final manager = initData.plugins;
    final staged = await manager.runtime.inspect(plugin.state.stagedDir!);
    if (!context.mounted) return;
    final optional = await showInstallSheet(
      context,
      staged,
      initial: plugin.state.grants.toSet(),
    );
    if (optional != null) await manager.install(staged, optional);
  }

  Future<void> _uninstall(BuildContext context, AppLocalizations l10n) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: appStyle.colors.card,
        content: Text(
          l10n.pl_uninstall_confirm(plugin.info.name),
          style: appStyle.fonts.B_16R.apply(color: appStyle.colors.textPrimary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.pl_uninstall),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    if (context.mounted) Navigator.pop(context);
    await initData.plugins.uninstall(plugin.id);
  }

  Widget _header(String text) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Text(
      text,
      style: appStyle.fonts.H_14px.apply(color: appStyle.colors.textPrimary),
    ),
  );
}
