import 'package:firka/api/news_api.dart';
import 'package:firka/app/app_state.dart';
import 'package:firka/core/extensions.dart';
import 'package:firka/core/logout.dart';
import 'package:firka/core/privacy.dart';
import 'package:firka/ui/theme/style.dart';
import 'package:firka_common/ui/components/firka_popup.dart';
import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_html_table/flutter_html_table.dart';
import 'package:majesticons_flutter/majesticons_flutter.dart';
import 'package:url_launcher/url_launcher_string.dart';

/// A picture in a news item. flutter_html draws an image's pixels as logical
/// pixels, so a 512px logo came out wider than the screen; it is drawn at the
/// screen's density instead. With the size the api measured, its space is kept
/// while it loads, so the text under it does not jump.
Widget _newsImage(ExtensionContext ext, double pixelRatio) {
  final image = Image.network(
    ext.attributes['src'] ?? '',
    scale: pixelRatio,
    fit: BoxFit.contain,
    errorBuilder: (_, _, _) => const SizedBox.shrink(),
  );
  final width = double.tryParse(ext.attributes['width'] ?? '') ?? 0;
  final height = double.tryParse(ext.attributes['height'] ?? '') ?? 0;
  if (width <= 0 || height <= 0) return image;
  return ConstrainedBox(
    constraints: BoxConstraints(maxWidth: width / pixelRatio),
    child: AspectRatio(aspectRatio: width / height, child: image),
  );
}

/// A news item or update note, with the buttons set on services.firka.app.
/// The text scrolls, the buttons stay at the bottom. Completes when closed.
Future<void> showNewsPopup(
  BuildContext context,
  AppInitialization data,
  NewsItem news,
) {
  final buttons = news.buttons.isEmpty
      ? [NewsButton(data.l10n.news_ok, '', primary: true)]
      : news.buttons;
  final rows = <List<NewsButton>>[];
  for (final button in buttons) {
    if (button.sameRow && rows.isNotEmpty) {
      rows.last.add(button);
    } else {
      rows.add([button]);
    }
  }
  TextStyle text(TextStyle style) =>
      style.apply(color: appStyle.colors.textPrimary);

  final scroll = ScrollController();

  return showDialog<void>(
    context: context,
    barrierColor: appStyle.colors.a15p,
    builder: (context) => Dialog(
      backgroundColor: appStyle.colors.background,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      // short enough that the page stays visible around it
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.7,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              popupIcon(Majesticon.megaphoneSolid),
              const SizedBox(height: 16),
              Text(
                headingText(news.title),
                textAlign: TextAlign.center,
                style: text(appStyle.fonts.H_H2),
              ),
              const SizedBox(height: 8),
              Text(
                [
                  news.createdAt.format(data.l10n, FormatMode.yyyymmdd),
                  if (news.version != null) 'v${news.version}',
                ].join(' · '),
                style: appStyle.fonts.B_14R.apply(
                  color: appStyle.colors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: RawScrollbar(
                  controller: scroll,
                  thumbVisibility: true,
                  thickness: 4,
                  radius: const Radius.circular(2),
                  thumbColor: appStyle.colors.accent,
                  child: SingleChildScrollView(
                    controller: scroll,
                    // room for the scrollbar next to the text
                    padding: const EdgeInsets.only(right: 12),
                    child: Html(
                      data: news.html,
                      onLinkTap: (url, map, element) {
                        if (url != null) {
                          launchUrlString(
                            url,
                            mode: LaunchMode.externalApplication,
                          );
                        }
                      },
                      extensions: [
                        const TableHtmlExtension(),
                        TagExtension(
                          tagsToExtend: {'img'},
                          builder: (ext) => _newsImage(
                            ext,
                            MediaQuery.devicePixelRatioOf(context),
                          ),
                        ),
                      ],
                      style: {
                        'body': Style.fromTextStyle(text(appStyle.fonts.B_16R))
                          ..margin = Margins.zero,
                        'h1': Style.fromTextStyle(text(appStyle.fonts.H_H2)),
                        'h2': Style.fromTextStyle(text(appStyle.fonts.H_18px)),
                        'h3': Style.fromTextStyle(text(appStyle.fonts.H_16px)),
                        'a': Style(
                          color: appStyle.colors.textPrimary,
                          backgroundColor: appStyle.colors.accent.withAlpha(
                            0x66,
                          ),
                          fontWeight: FontWeight.w600,
                          textDecoration: TextDecoration.none,
                        ),
                        'th': Style(
                          fontWeight: FontWeight.w600,
                          padding: HtmlPaddings.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          border: Border.all(
                            color: appStyle.colors.textTertiary,
                          ),
                        ),
                        'td': Style(
                          padding: HtmlPaddings.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          border: Border.all(
                            color: appStyle.colors.textTertiary,
                          ),
                        ),
                        // by default a quote is only indented, with no mark
                        'blockquote': Style(
                          color: appStyle.colors.textSecondary,
                          margin: Margins.only(top: 8, bottom: 8),
                          padding: HtmlPaddings.only(left: 12),
                          border: Border(
                            left: BorderSide(
                              color: appStyle.colors.accent,
                              width: 3,
                            ),
                          ),
                        ),
                        // flutter_html draws a bare hr about 300px tall, in
                        // black
                        'hr': Style(
                          height: Height(1),
                          margin: Margins.symmetric(vertical: 12),
                          border: Border(
                            top: BorderSide(
                              color: appStyle.colors.textTertiary,
                            ),
                          ),
                        ),
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              for (final (i, row) in rows.indexed) ...[
                if (i > 0) const SizedBox(height: 8),
                Row(
                  spacing: 8,
                  children: [
                    for (final button in row)
                      Expanded(
                        child: popupButton(
                          label: button.label,
                          color: button.primary
                              ? appStyle.colors.accent
                              : appStyle.colors.buttonSecondaryFill,
                          onTap: () {
                            Navigator.of(context).pop();
                            if (button.url == acceptPrivacyAction) {
                              acceptPrivacyPolicy();
                            } else if (button.url == logoutAction) {
                              logOut(initData);
                            } else if (button.url.startsWith('/')) {
                              appRouter?.push(button.url);
                            } else if (button.url.isNotEmpty) {
                              launchUrlString(
                                button.url,
                                mode: LaunchMode.externalApplication,
                              );
                            }
                          },
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  ).whenComplete(scroll.dispose);
}
