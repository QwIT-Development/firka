import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/core/settings/settings_schema.dart';
import 'package:flutter/material.dart';

/// In left-handed mode the buttons sit under the title on the left, where
/// the left thumb reaches them.
bool get _leftHanded => Settings.leftHandedMode.value;

/// How much taller the header gets with the buttons under the title.
double get ttHeaderExtra => _leftHanded ? 36 : 0;

/// The title alone is 4px shorter than the button row it otherwise shares.
double get ttHeaderTop => _leftHanded ? 24 : 20;

/// The timetable's title and its buttons, side by side or stacked.
class TtHeaderRow extends StatelessWidget {
  final List<Widget> children;

  const TtHeaderRow({required this.children, super.key});

  @override
  Widget build(BuildContext context) {
    if (_leftHanded) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: children,
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: children,
    );
  }
}
