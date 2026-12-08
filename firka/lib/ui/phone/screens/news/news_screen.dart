import 'package:firka/api/news_api.dart';
import 'package:firka/app/app_state.dart';
import 'package:firka/core/extensions.dart';
import 'package:firka/core/news.dart';
import 'package:firka/core/state/firka_state.dart';
import 'package:firka/ui/components/common_bottom_sheets.dart';
import 'package:firka/ui/shared/back_header.dart';
import 'package:firka/ui/theme/style.dart';
import 'package:firka_common/ui/components/firka_card.dart';
import 'package:flutter/material.dart';

/// Every published news item and update note, newest first.
class NewsScreen extends StatefulWidget {
  final AppInitialization data;

  const NewsScreen(this.data, {super.key});

  @override
  State<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends FirkaState<NewsScreen> {
  List<NewsItem> _news = cachedNews();

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final news = await refreshNews();
    if (news != null && mounted) setState(() => _news = news);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.data.l10n;

    return Scaffold(
      backgroundColor: appStyle.colors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 25, 20, 24),
            children: [
              BackHeader(l10n.news_title),
              const SizedBox(height: 20),
              if (_news.isEmpty)
                Text(
                  l10n.news_empty,
                  style: appStyle.fonts.B_16R.apply(
                    color: appStyle.colors.textSecondary,
                  ),
                ),
              for (final news in _news) ...[
                GestureDetector(
                  onTap: () => showNewsBottomSheet(context, widget.data, news),
                  child: FirkaCard.single(
                    margin: EdgeInsets.zero,
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 4,
                      children: [
                        Text(
                          news.title,
                          style: appStyle.fonts.B_16SB.apply(
                            color: appStyle.colors.textPrimary,
                          ),
                        ),
                        Text(
                          [
                            news.createdAt.format(l10n, FormatMode.yyyymmdd),
                            if (news.version != null) 'v${news.version}',
                          ].join(' · '),
                          style: appStyle.fonts.B_14R.apply(
                            color: appStyle.colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
