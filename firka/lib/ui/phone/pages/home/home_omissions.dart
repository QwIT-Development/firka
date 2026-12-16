import 'dart:async';

import 'package:firka/ui/components/dave_refresh.dart';
import 'package:firka/core/news.dart';
import 'package:firka/ui/components/tab_chips.dart';
import 'package:firka/core/extensions.dart';
import 'package:firka/ui/shared/dave_mascot.dart';
import 'package:firka/routing/nav_layout.dart';
import 'dart:collection';

import 'package:firka/ui/phone/widgets/info_card.dart';
import 'package:firka/ui/phone/widgets/omission_bar.dart';
import 'package:firka_common/data/models/omission_cache_model.dart';
import 'package:firka_common/data/models/subject_cache_model.dart';
import 'package:firka_common/data/util.dart';
import 'package:firka_common/ui/shared/firka_icon.dart';
import 'package:isar_community/isar.dart';
import 'package:kreta_api/kreta_api.dart';
import 'package:firka_common/ui/components/firka_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:firka/core/state/firka_state.dart';
import 'package:firka/app/app_state.dart';
import 'package:firka/core/bloc/home_refresh_cubit.dart';
import 'package:firka/ui/shared/back_header.dart';
import 'package:firka/ui/theme/style.dart';
import 'package:go_router/go_router.dart';
import 'package:majesticons_flutter/majesticons_flutter.dart';
import 'package:firka_common/core/subject_overrides.dart';

class HomeOmissionsScreen extends StatefulWidget {
  final AppInitialization data;

  /// Opened from "Több" over the whole screen, with a back header
  final bool pushed;

  const HomeOmissionsScreen(this.data, {this.pushed = false, super.key});

  @override
  State<StatefulWidget> createState() => _HomeOmissionsScreen();
}

class _HomeOmissionsScreen extends FirkaState<HomeOmissionsScreen> {
  /// "Hiányzások" or "Késések": a late arrival is an omission with minutes
  bool _lates = false;

  /// "Hiányok": the missing homework and equipment notes instead
  bool _missing = false;

  @override
  Widget build(BuildContext context) {
    return BlocListener<HomeRefreshCubit, HomeRefreshState>(
      listenWhen: (previous, current) =>
          current.refreshTrigger != previous.refreshTrigger,
      listener: (context, state) {
        setState(() {});
      },
      child: _buildContent(context),
    );
  }

  int get _tab => _missing ? 2 : (_lates ? 1 : 0);

  void _showTab(int tab) => setState(() {
    _lates = tab == 1;
    _missing = tab == 2;
  });

  Widget _buildContent(BuildContext context) {
    final omissionItems = widget.data.client!.cache
        .getOmissions()
        .findAllSync()
        .where((o) => ((o.lateMins ?? 0) > 0) == _lates)
        .toList();

    final overallExcused = omissionItems
        .where((o) => o.state == OmissionState.excused)
        .length;

    final overallUnexcused = omissionItems
        .where((o) => o.state == OmissionState.unexcused)
        .length;

    final overallPending = omissionItems
        .where((o) => o.state == OmissionState.pending)
        .length;

    return Padding(
      padding: const EdgeInsets.only(left: 20.0, right: 20.0, top: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // From "Több" the header leads back home, in the bar it is a tab
          ValueListenableBuilder(
            valueListenable: navLayout,
            builder: (context, layout, _) => widget.pushed
                ? BackHeader(widget.data.l10n.omissions)
                : BackHeader(
                    widget.data.l10n.omissions,
                    back: !layout.bar.contains(NavItem.absences),
                    onTap: () => context.go('/home'),
                  ),
          ),
          SizedBox(height: 20),
          TabChips(
            labels: [
              widget.data.l10n.om_tab_absences,
              widget.data.l10n.om_tab_lates,
              widget.data.l10n.om_tab_missing,
            ],
            selected: _tab,
            onSelected: _showTab,
          ),
          SizedBox(height: 20),
          Expanded(
            // a swipe moves between the tabs like a tap on the chips
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onHorizontalDragEnd: (details) {
                final v = details.primaryVelocity ?? 0;
                if (v.abs() < 300) return;
                _showTab((_tab + (v < 0 ? 1 : -1)).clamp(0, 2));
              },
              child: TabPage(
                index: _missing ? 2 : (_lates ? 1 : 0),
                expand: true,
                child: _missing
                    ? _missingList()
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            spacing: 10,
                            children: [
                              Expanded(
                                child: FirkaCard.single(
                                  margin: EdgeInsets.zero,
                                  padding: EdgeInsets.symmetric(vertical: 16),
                                  child: Column(
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        spacing: 4,
                                        children: [
                                          FirkaIconWidget(
                                            FirkaIconType.majesticonsLocal,
                                            "checkSolid",
                                            size: 12.0,
                                            color: appStyle.colors.accent,
                                          ),
                                          Text(
                                            overallExcused.toString(),
                                            style: appStyle.fonts.H_18px
                                                .copyWith(
                                                  color: appStyle
                                                      .colors
                                                      .textPrimary,
                                                ),
                                          ),
                                        ],
                                      ),
                                      Text(
                                        initData.l10n.omission_state_excused,
                                        style: appStyle.fonts.B_16R.copyWith(
                                          color: appStyle.colors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Expanded(
                                child: FirkaCard.single(
                                  margin: EdgeInsets.zero,
                                  padding: EdgeInsets.symmetric(vertical: 16),
                                  child: Column(
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        spacing: 4,
                                        children: [
                                          FirkaIconWidget(
                                            FirkaIconType.majesticons,
                                            Majesticon.timerSolid,
                                            size: 12.0,
                                            color:
                                                appStyle.colors.warningAccent,
                                          ),
                                          Text(
                                            overallPending.toString(),
                                            style: appStyle.fonts.H_18px
                                                .copyWith(
                                                  color: appStyle
                                                      .colors
                                                      .warningAccent,
                                                ),
                                          ),
                                        ],
                                      ),
                                      Text(
                                        initData.l10n.omission_state_pending,
                                        style: appStyle.fonts.B_16R.copyWith(
                                          color: appStyle.colors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Expanded(
                                child: FirkaCard.single(
                                  margin: EdgeInsets.zero,
                                  padding: EdgeInsets.symmetric(vertical: 16),
                                  child: Column(
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        spacing: 4,
                                        children: [
                                          FirkaIconWidget(
                                            FirkaIconType.majesticons,
                                            Majesticon.restrictedSolid,
                                            size: 12.0,
                                            color: appStyle.colors.errorAccent,
                                          ),
                                          Text(
                                            overallUnexcused.toString(),
                                            style: appStyle.fonts.H_18px
                                                .copyWith(
                                                  color: appStyle
                                                      .colors
                                                      .errorAccent,
                                                ),
                                          ),
                                        ],
                                      ),
                                      Text(
                                        initData.l10n.omission_state_unexcused,
                                        style: appStyle.fonts.B_16R.copyWith(
                                          color: appStyle.colors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 10),
                          OmissionBar(),
                          SizedBox(height: 20),
                          Expanded(
                            child: DaveRefresh(
                              onRefresh: () {
                                unawaited(showNewNews());
                                return widget.data.client!.pullRefresh(
                                  () => widget.data.client!.getOmissions(),
                                );
                              },
                              child: ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                children: [
                                  Text(
                                    initData.l10n.subjects,
                                    style: appStyle.fonts.H_14px.copyWith(
                                      color: appStyle.colors.textPrimary,
                                    ),
                                  ),
                                  SizedBox(height: 10),
                                  ...omissionItems
                                      .fold(
                                        LinkedHashMap<
                                          SubjectCacheModel,
                                          List<OmissionCacheModel>
                                        >(
                                          equals: (a, b) =>
                                              a.cacheKey == b.cacheKey,
                                          hashCode: (a) => a.cacheKey,
                                        ),
                                        (map, o) => map
                                          ..putIfAbsent(
                                            o.lesson
                                                .loadAndGet()!
                                                .subject
                                                .loadAndGet()!,
                                            () => [],
                                          ).add(o),
                                      )
                                      .entries
                                      .map((entry) {
                                        final excused = entry.value
                                            .where(
                                              (o) =>
                                                  o.state ==
                                                  OmissionState.excused,
                                            )
                                            .length;

                                        final unexcused = entry.value
                                            .where(
                                              (o) =>
                                                  o.state ==
                                                  OmissionState.unexcused,
                                            )
                                            .length;

                                        final pending = entry.value
                                            .where(
                                              (o) =>
                                                  o.state ==
                                                  OmissionState.pending,
                                            )
                                            .length;

                                        return FirkaCard.single(
                                          height: 64,
                                          margin: EdgeInsets.only(bottom: 10),
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 16,
                                          ),
                                          child: Row(
                                            spacing: 12,
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              InfoCard.buildSubject(
                                                appStyle.colors.accent,
                                                entry.key,
                                              ),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  spacing: 2,
                                                  children: [
                                                    Text(
                                                      entry.key.displayName,
                                                      style: appStyle
                                                          .fonts
                                                          .B_16SB
                                                          .copyWith(
                                                            color: appStyle
                                                                .colors
                                                                .textPrimary,
                                                          ),
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                    Row(
                                                      spacing: 4,
                                                      children: [
                                                        FirkaIconWidget(
                                                          FirkaIconType
                                                              .majesticonsLocal,
                                                          "checkSolid",
                                                          size: 12.0,
                                                          color: appStyle
                                                              .colors
                                                              .accent,
                                                        ),
                                                        Text(
                                                          excused.toString(),
                                                          style: appStyle
                                                              .fonts
                                                              .B_14R
                                                              .copyWith(
                                                                color: appStyle
                                                                    .colors
                                                                    .textSecondary,
                                                              ),
                                                        ),
                                                        SizedBox(width: 4),
                                                        FirkaIconWidget(
                                                          FirkaIconType
                                                              .majesticons,
                                                          Majesticon.timerSolid,
                                                          size: 12.0,
                                                          color: appStyle
                                                              .colors
                                                              .warningAccent,
                                                        ),
                                                        Text(
                                                          pending.toString(),
                                                          style: appStyle
                                                              .fonts
                                                              .B_14R
                                                              .copyWith(
                                                                color: appStyle
                                                                    .colors
                                                                    .textSecondary,
                                                              ),
                                                        ),
                                                        SizedBox(width: 4),
                                                        FirkaIconWidget(
                                                          FirkaIconType
                                                              .majesticons,
                                                          Majesticon
                                                              .restrictedLine,
                                                          size: 12.0,
                                                          color: appStyle
                                                              .colors
                                                              .errorAccent,
                                                        ),
                                                        Text(
                                                          unexcused.toString(),
                                                          style: appStyle
                                                              .fonts
                                                              .B_14R
                                                              .copyWith(
                                                                color: appStyle
                                                                    .colors
                                                                    .textSecondary,
                                                              ),
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      }),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// KRÉTA's notes about missing homework or equipment, newest first.
  Widget _missingList() {
    final l10n = widget.data.l10n;
    final notes = widget.data.client!.cache.getMessages().findAllSync().where((
      m,
    ) {
      final type = (m.type ?? '').toLowerCase();
      return type.contains('hiany') || type.contains('hiány');
    }).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    if (notes.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const DaveMascot(width: 40, height: 40),
            const SizedBox(height: 12),
            Text(
              l10n.om_no_missing,
              textAlign: TextAlign.center,
              style: appStyle.fonts.B_16R.apply(
                color: appStyle.colors.textSecondary,
              ),
            ),
          ],
        ),
      );
    }
    final byDay = notes.groupList((m) => m.createdAt);
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        for (final day in byDay.entries) ...[
          Text(
            day.key.format(l10n, FormatMode.main),
            style: appStyle.fonts.B_16R.apply(
              color: appStyle.colors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          for (final note in day.value) ...[
            InfoCard.messageItem(note),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}
