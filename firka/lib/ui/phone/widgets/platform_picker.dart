import 'package:firka_common/ui/components/firka_bottom_sheet.dart';
import 'package:firka_common/ui/components/firka_card.dart';
import 'package:firka_api/firka_api.dart';
import 'package:flutter/material.dart';

import 'package:firka/ui/theme/style.dart';

/// The platforms a login can choose from: a platform without subs is a leaf,
/// one with subs has a leaf per sub.
typedef PlatformGroup = ({String name, List<LoginPlatform> leaves});

List<PlatformGroup> platformGroups(BackendRegistry backends) {
  final groups = <PlatformGroup>[];
  for (final platform in backends.all.expand((b) => b.platforms)) {
    groups.add(
      platform.subs.isEmpty
          ? (name: platform.name, leaves: [platform])
          : (name: platform.name, leaves: platform.subs),
    );
  }
  return groups;
}

/// Asks which school system to log in to. Groups of one leaf show only their
/// leaf; the others show their name above their leaves.
Future<LoginPlatform?> showPlatformPicker(
  BuildContext context,
  BackendRegistry backends, {
  required String title,
}) async {
  final groups = platformGroups(backends);
  return showFirkaModalSheet<LoginPlatform>(
    context,
    builder: (BuildContext context) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: appStyle.colors.card,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: appStyle.fonts.H_18px.apply(
                        color: appStyle.colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (final group in groups) ...[
                      if (group.leaves.length > 1) ...[
                        Padding(
                          padding: const EdgeInsets.only(
                            left: 4,
                            top: 8,
                            bottom: 4,
                          ),
                          child: Text(
                            group.name,
                            style: appStyle.fonts.B_14SB.apply(
                              color: appStyle.colors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                      for (final leaf in group.leaves)
                        GestureDetector(
                          onTap: () => Navigator.of(context).pop(leaf),
                          child: FirkaCard(
                            height: 52,
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            left: [
                              Text(
                                leaf.name,
                                style: appStyle.fonts.B_16R.apply(
                                  color: appStyle.colors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
