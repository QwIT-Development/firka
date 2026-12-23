import 'package:firka/app/app_state.dart';
import 'package:firka/plugins/ui/majesticons_by_name.dart';
import 'package:firka/plugins/ui/plugin_ui_bus.dart';
import 'package:firka/ui/components/dave_refresh.dart';
import 'package:firka/ui/components/firka_button.dart';
import 'package:firka_plugin_core/firka_plugin_core.dart';
import 'package:firka_plugin_core/wit.dart' as wit;
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firka_common/ui/shared/back_header.dart';
import 'package:firka_common/ui/components/firka_card.dart';
import 'package:firka_common/ui/components/filled_circle.dart';
import 'package:firka_common/ui/components/firka_icon_button.dart';
import 'package:firka_common/ui/components/grade.dart';
import 'package:firka_common/ui/components/heading.dart';
import 'package:firka_common/ui/components/stats_table.dart';
import 'package:firka_common/ui/components/tab_chips.dart';
import 'package:firka_common/ui/components/tinted_icon_circle.dart';
import 'package:firka_common/ui/shared/delayed_spinner.dart';
import 'package:firka_common/ui/shared/firka_icon.dart';
import 'package:firka_common/ui/theme/style.dart';
import 'package:majesticons_flutter/majesticons_flutter.dart';
import 'package:path/path.dart' as p;

part 'plugin_tree_view.dart';

/// One surface a plugin draws on, `screen:<id>` or `sheet:<id>`
class PluginView extends StatefulWidget {
  const PluginView({super.key, required this.pluginId, required this.surface});

  final String pluginId;
  final String surface;

  @override
  State<PluginView> createState() => _PluginViewState();
}

class _PluginViewState extends State<PluginView> {
  wit.UiTree? _tree;
  Object? _error;
  bool _busy = false;
  int _load = 0;

  @override
  void initState() {
    super.initState();
    PluginUiBus.instance.addListener(_invalidated);
    _loadTree();
  }

  @override
  void didUpdateWidget(PluginView old) {
    super.didUpdateWidget(old);
    if (old.pluginId != widget.pluginId || old.surface != widget.surface) {
      _tree = null;
      _error = null;
      _loadTree();
    }
  }

  @override
  void dispose() {
    PluginUiBus.instance.removeListener(_invalidated);
    super.dispose();
  }

  void _invalidated() {
    if (PluginUiBus.instance.takeInvalidation(
      widget.pluginId,
      widget.surface,
    )) {
      _loadTree();
    }
  }

  Future<void> _loadTree() async {
    final load = ++_load;
    setState(() => _busy = true);
    try {
      final tree = await initData.plugins.runtime.render(
        widget.pluginId,
        widget.surface,
      );
      if (!mounted || load != _load) return;
      setState(() {
        _tree = tree;
        _error = null;
        _busy = false;
      });
    } catch (e) {
      if (!mounted || load != _load) return;
      setState(() {
        _error = e;
        _busy = false;
      });
    }
  }

  Future<void> _onEvent(String handler, wit.EventData data) async {
    try {
      final tree = await initData.plugins.runtime.handleEvent(
        widget.pluginId,
        wit.UiEvent(surface: widget.surface, handler: handler, data: data),
      );
      if (mounted && tree != null) setState(() => _tree = tree);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    if (error != null) return _PluginError(error);
    final tree = _tree;
    if (tree == null) {
      return const Center(child: DelayedSpinnerWidget());
    }
    return Stack(
      children: [
        PluginTreeView(
          tree: tree,
          onEvent: _onEvent,
          pluginDir: _pluginDir(widget.pluginId),
        ),
        // A slow handler keeps the old tree, only the input is covered
        if (_busy) const ModalBarrier(color: Color(0x00000000)),
      ],
    );
  }
}

String? _pluginDir(String pluginId) {
  final plugin = initData.plugins.byId(pluginId);
  return plugin?.info.dir;
}

class _PluginError extends StatelessWidget {
  const _PluginError(this.error);

  final Object error;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            Text(
              initData.l10n.pluginLoadFailed,
              style: appStyle.fonts.B_16R.apply(
                color: appStyle.colors.textPrimary,
              ),
            ),
            Text(
              switch (error) {
                PluginCallError(:final kind, :final message) =>
                  '${kind.name}: $message',
                _ => error.toString(),
              },
              textAlign: TextAlign.center,
              style: appStyle.fonts.B_12R.apply(
                color: appStyle.colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Route `/plugin/:id/:screen`
class PluginScreenPage extends StatelessWidget {
  const PluginScreenPage({
    super.key,
    required this.pluginId,
    required this.screenId,
  });

  final String pluginId;
  final String screenId;

  @override
  Widget build(BuildContext context) {
    final plugin = initData.plugins.byId(pluginId);
    final available =
        plugin != null &&
        plugin.running &&
        plugin.allows('ui.screen') &&
        plugin.info.screens.any((s) => s.id == screenId);
    return Scaffold(
      backgroundColor: appStyle.colors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 25, 20, 20),
          child: !available
              ? Center(
                  child: Text(
                    initData.l10n.pluginNotAvailable,
                    style: appStyle.fonts.B_16R.apply(
                      color: appStyle.colors.textSecondary,
                    ),
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    BackHeader(
                      _title(
                        pluginId,
                        plugin.info.screens
                            .firstWhere((s) => s.id == screenId)
                            .title,
                      ),
                    ),
                    Expanded(
                      child: PluginView(
                        pluginId: pluginId,
                        surface: 'screen:$screenId',
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

String _title(String pluginId, String label) =>
    initData.plugins.runtime.label(pluginId, label);
