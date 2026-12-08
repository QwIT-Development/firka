import 'package:firka/api/news_api.dart';
import 'package:firka/app/app_state.dart';
import 'package:firka_common/core/extensions.dart';
import 'package:firka/core/news.dart';
import 'package:firka_common/core/state/firka_state.dart';
import 'package:firka/ui/components/firka_popup.dart';
import 'package:firka_common/ui/shared/back_header.dart';
import 'package:firka_common/ui/shared/dave_mascot.dart';
import 'package:firka_common/ui/theme/style.dart';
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
          // no stretch or glow at the ends on android
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(
              context,
            ).copyWith(overscroll: false),
            child: CustomScrollView(
              // so pulling to refresh works on the empty page too
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 25, 20, 20),
                  sliver: SliverToBoxAdapter(
                    child: BackHeader(l10n.news_title),
                  ),
                ),
                if (_news.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const DaveMascot(width: 40, height: 40),
                          const SizedBox(height: 12),
                          Text(
                            l10n.news_empty,
                            textAlign: TextAlign.center,
                            style: appStyle.fonts.B_16R.apply(
                              color: appStyle.colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    sliver: SliverList.list(
                      children: [
                        for (final news in _news) ...[
                          GestureDetector(
                            onTap: () =>
                                showNewsPopup(context, widget.data, news),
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
                                      news.createdAt.format(
                                        l10n,
                                        FormatMode.yyyymmdd,
                                      ),
                                      if (news.version != null)
                                        'v${news.version}',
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}
