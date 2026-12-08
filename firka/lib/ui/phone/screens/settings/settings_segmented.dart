import 'package:flutter/material.dart';

import 'package:firka_common/core/settings/setting.dart';
import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/ui/phone/screens/settings/settings_metrics.dart';
import 'package:firka_common/ui/theme/style.dart';

/// Picks one value of an enum setting, one label per value in order
class SettingsSegmented<T extends Enum> extends StatelessWidget {
  final EnumSetting<T> setting;
  final List<String> labels;
  final VoidCallback onChanged;

  const SettingsSegmented({
    super.key,
    required this.setting,
    required this.labels,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final selected = Settings.get(setting);
    return Container(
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
                onTap: () async {
                  await Settings.set(setting, setting.values[i]);
                  onChanged();
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected.index == i
                        ? appStyle.colors.a15p
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    labels[i],
                    style: selected.index == i
                        ? appStyle.fonts.B_16SB.apply(
                            color: appStyle.colors.textPrimary,
                          )
                        : appStyle.fonts.B_16R.apply(
                            color: appStyle.colors.textSecondary,
                          ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
