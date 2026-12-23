import 'dart:async';

import 'package:firka/ui/components/dave_refresh.dart';
import 'package:firka/core/news.dart';
import 'package:firka/app/app_state.dart';
import 'package:firka/core/extensions.dart';
import 'package:firka/core/state/firka_state.dart';
import 'package:firka/ui/phone/widgets/info_card.dart';
import 'package:firka_common/ui/shared/back_header.dart';
import 'package:firka/ui/theme/style.dart';
import 'package:flutter/material.dart';
import 'package:isar_community/isar.dart';

/// Every notice and info board message, newest first, by day like the feed.
class MessagesScreen extends StatefulWidget {
  final AppInitialization data;

  /// Opened from the bottom bar, so it has no back arrow
  final bool tab;

  const MessagesScreen(this.data, {this.tab = false, super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends FirkaState<MessagesScreen> {
  @override
  Widget build(BuildContext context) {
    final messages = widget.data.client!.cache.getMessages().findAllSync()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final byDay = messages.groupList((m) => m.createdAt);

    return Scaffold(
      // As a tab it sits on the shell's background
      backgroundColor: widget.tab
          ? Colors.transparent
          : appStyle.colors.background,
      body: SafeArea(
        child: DaveRefresh(
          onRefresh: () async {
            unawaited(showNewNews());
            await widget.data.client!.refreshHomeFeed();
            if (mounted) setState(() {});
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 25, 20, 24),
            children: [
              BackHeader(widget.data.l10n.s_n_messages, back: !widget.tab),
              const SizedBox(height: 20),
              for (final day in byDay.entries) ...[
                Text(
                  day.key.format(widget.data.l10n, FormatMode.main),
                  style: appStyle.fonts.B_16R.apply(
                    color: appStyle.colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                for (final message in day.value) ...[
                  InfoCard.messageItem(message),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
