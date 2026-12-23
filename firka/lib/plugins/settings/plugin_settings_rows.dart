import 'dart:convert';

import 'package:firka/app/app_state.dart';
import 'package:firka/ui/phone/screens/settings/settings_metrics.dart';
import 'package:firka/ui/phone/screens/settings/settings_toggle.dart';
import 'package:firka/ui/theme/style.dart';
import 'package:firka_common/ui/components/firka_card.dart';
import 'package:firka_plugin_core/firka_plugin_core.dart';
import 'package:firka_plugin_core/wit.dart' as wit;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The rows of a plugin's own `[[settings]]`, in manifest order, a header per
/// `group`. Values come from the running plugin and are written back through it,
/// so the plugin hears each change.
class PluginSettingsRows extends StatefulWidget {
  final String pluginId;
  final List<SettingInfo> settings;

  const PluginSettingsRows({
    required this.pluginId,
    required this.settings,
    super.key,
  });

  @override
  State<PluginSettingsRows> createState() => _PluginSettingsRowsState();
}

class _PluginSettingsRowsState extends State<PluginSettingsRows> {
  Map<String, wit.Value>? _values;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final values = await initData.plugins.settings(widget.pluginId);
      if (mounted) setState(() => _values = values);
    } catch (e) {
      // a plugin that failed to start keeps its defaults, so the page still works
      if (mounted) setState(() => _values = {});
    }
  }

  Future<void> _set(SettingInfo setting, wit.Value value) async {
    setState(() => _values![setting.key] = value);
    await initData.plugins.setSetting(widget.pluginId, setting.key, value);
  }

  wit.Value _of(SettingInfo setting) =>
      _values![setting.key] ?? _default(setting);

  static wit.Value _default(SettingInfo setting) =>
      wit.Value.fromJson(jsonDecode(setting.defaultJson));

  @override
  Widget build(BuildContext context) {
    if (_values == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final widgets = <Widget>[];
    String? group;
    for (final setting in widget.settings) {
      if (setting.group != group) {
        group = setting.group;
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 14, bottom: 4),
            child: Text(
              group ?? '',
              style: appStyle.fonts.H_14px.apply(
                color: appStyle.colors.textPrimary,
              ),
            ),
          ),
        );
      }
      widgets.add(_row(context, setting));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: widgets,
    );
  }

  Widget _row(BuildContext context, SettingInfo setting) =>
      switch (setting.kind) {
        'bool' => _card(
          context,
          setting,
          SettingsToggle(
            value: _bool(setting),
            scale: settingsScale(context),
            onChanged: (v) => _set(setting, wit.ValueBoolean(v)),
          ),
        ),
        'enum' => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            _title(setting),
            _Segmented(
              labels: [for (final o in setting.options) o.label],
              selected: setting.options.indexWhere(
                (o) => o.value == _string(setting),
              ),
              onSelect: (i) =>
                  _set(setting, wit.ValueStr(setting.options[i].value)),
            ),
          ],
        ),
        'int' || 'double' when setting.min != null && setting.max != null =>
          _slider(context, setting),
        'int' || 'double' => _card(
          context,
          setting,
          SizedBox(
            width: 96,
            child: _Field(
              key: ValueKey('${setting.key}:${_number(setting)}'),
              text: setting.kind == 'int'
                  ? _number(setting).round().toString()
                  : _number(setting).toString(),
              format: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.-]'))],
              onSubmit: (t) => _set(setting, _numberValue(setting, t)),
            ),
          ),
        ),
        'string' || 'color' => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            _title(setting),
            _Field(
              key: ValueKey('${setting.key}:${_string(setting)}'),
              text: _string(setting),
              onSubmit: (t) => _set(setting, wit.ValueStr(t)),
              suffix: setting.kind != 'color' ? null : _swatch(setting),
            ),
          ],
        ),
        _ => SizedBox(),
      };

  Widget _card(BuildContext context, SettingInfo setting, Widget right) =>
      FirkaCard(
        height: settingsItemHeight * settingsScale(context),
        rounding: settingsItemRounding * settingsScale(context),
        padding: settingsItemPadding,
        left: [_title(setting)],
        right: [right],
      );

  Widget _title(SettingInfo setting) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 2,
    children: [
      Text(
        setting.label,
        style: appStyle.fonts.B_16SB.apply(color: appStyle.colors.textPrimary),
      ),
      if (setting.subtitle case final subtitle?)
        Text(
          subtitle,
          style: appStyle.fonts.B_14R.apply(
            color: appStyle.colors.textSecondary,
          ),
        ),
    ],
  );

  Widget _slider(BuildContext context, SettingInfo setting) {
    final value = _number(setting);
    final step = setting.step;
    final shown =
        setting.kind == 'int' || step != null && step == step.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toString();

    return _card(
      context,
      setting,
      SizedBox(
        width: 150,
        child: Row(
          children: [
            Expanded(
              child: Slider(
                min: setting.min!,
                max: setting.max!,
                value: value.clamp(setting.min!, setting.max!),
                divisions: step == null
                    ? null
                    : ((setting.max! - setting.min!) / step).round(),
                thumbColor: appStyle.colors.accent,
                activeColor: appStyle.colors.secondary,
                inactiveColor: appStyle.colors.a15p,
                onChanged: (_) {},
                onChangeEnd: (v) =>
                    _set(setting, _numberValue(setting, v.toString())),
              ),
            ),
            Text(
              shown,
              style: appStyle.fonts.B_16R.apply(
                color: appStyle.colors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _bool(SettingInfo setting) => switch (_of(setting)) {
    wit.ValueBoolean(:final value) => value,
    _ => false,
  };

  String _string(SettingInfo setting) => switch (_of(setting)) {
    wit.ValueStr(:final value) => value,
    _ => '',
  };

  double _number(SettingInfo setting) => switch (_of(setting)) {
    wit.ValueInt(:final value) => value.toDouble(),
    wit.ValueFloat(:final value) => value,
    _ => 0,
  };

  wit.Value _numberValue(SettingInfo setting, String text) {
    final v = double.tryParse(text) ?? _number(setting);
    return setting.kind == 'int' ? wit.ValueInt(v.round()) : wit.ValueFloat(v);
  }

  Widget _swatch(SettingInfo setting) {
    final hex = _string(setting);
    final argb = int.tryParse(hex.replaceFirst('#', ''), radix: 16);
    final color = argb == null ? null : Color(argb);

    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: appStyle.colors.a15p),
      ),
    );
  }
}

/// One label per option, as the enum rows of the app's own settings
class _Segmented extends StatelessWidget {
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelect;

  const _Segmented({
    required this.labels,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: appStyle.colors.card,
      borderRadius: BorderRadius.circular(settingsItemRounding),
    ),
    child: Row(
      children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: GestureDetector(
              onTap: () => onSelect(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected == i
                      ? appStyle.colors.a15p
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  labels[i],
                  textAlign: TextAlign.center,
                  style:
                      (selected == i
                              ? appStyle.fonts.B_16SB
                              : appStyle.fonts.B_16R)
                          .apply(
                            color: selected == i
                                ? appStyle.colors.textPrimary
                                : appStyle.colors.textSecondary,
                          ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// A text field that reports its value when submitted or left
class _Field extends StatefulWidget {
  final String text;
  final List<TextInputFormatter>? format;
  final ValueChanged<String> onSubmit;
  final Widget? suffix;

  const _Field({
    super.key,
    required this.text,
    required this.onSubmit,
    this.format,
    this.suffix,
  });

  @override
  State<_Field> createState() => _FieldState();
}

class _FieldState extends State<_Field> {
  late final _controller = TextEditingController(text: widget.text);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text;
    if (text != widget.text) widget.onSubmit(text);
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _controller,
    inputFormatters: widget.format,
    textAlign: TextAlign.right,
    style: appStyle.fonts.B_16R.apply(color: appStyle.colors.textPrimary),
    decoration: InputDecoration(
      isDense: true,
      suffixIcon: widget.suffix,
      border: const UnderlineInputBorder(),
    ),
    onSubmitted: (_) => _submit(),
  );
}
