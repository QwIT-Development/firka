import 'dart:async';

import 'package:firka/app/app_state.dart';
import 'package:firka_api/firka_api.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:majesticons_flutter/majesticons_flutter.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:firka/ui/shared/dave_mascot.dart';

import 'package:firka/api/login_finish.dart';
import 'package:firka/core/state/firka_state.dart';
import 'package:firka/ui/theme/style.dart';

/// KRÉTA's two-factor page only moves between its one-digit boxes on keydown
/// and paste. Code autofill and some keyboards send neither, so the whole code
/// ends up in one box. This spreads it over the boxes.
const _spreadOtpScript = r'''
document.oninput = (event) => {
  const boxes = [...document.querySelectorAll('.otp input[id]:not(:disabled)')];
  const index = boxes.indexOf(event.target);
  if (index < 0) return;
  const chars = event.target.value.replace(/[^a-z0-9]/gi, '');
  if (!chars) return;
  const start = chars.length >= boxes.length ? 0 : index;
  boxes.slice(start).forEach((box, i) => {
    if (i < chars.length) box.value = chars[i];
  });
  boxes[Math.min(start + chars.length, boxes.length - 1)].focus();
};
''';

class LoginWebviewWidget extends StatefulWidget {
  final AppInitialization data;
  final WebLogin login;

  /// The [LoginPlatform] leaf to log in on
  final String platform;
  final String? username;
  final String? institution;

  const LoginWebviewWidget(
    this.data, {
    required this.login,
    required this.platform,
    this.username,
    this.institution,
    super.key,
  });

  @override
  State<LoginWebviewWidget> createState() => _LoginWebviewWidgetState();
}

class _LoginWebviewWidgetState extends FirkaState<LoginWebviewWidget>
    with TickerProviderStateMixin {
  late WebViewController _webViewController;
  bool _isLoading = true;
  bool _completingLogin = false;
  AnimationController? _fadeAnimationController;
  Animation<double>? _fadeAnimation;
  late String _displayHost;
  late String _displayPath;

  @override
  void initState() {
    super.initState();

    _fadeAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 1.0,
      end: 0.0,
    ).animate(_fadeAnimationController!);

    _displayHost = '';
    _displayPath = '';

    _webViewController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (String url) {
            unawaited(_webViewController.runJavaScript(_spreadOtpScript));
            Timer(Duration.zero, () {
              if (mounted) {
                setState(() {
                  _isLoading = false;
                });
                _fadeAnimationController?.forward().then((_) {
                  _fadeAnimationController?.reset();
                });
              }
            });
          },
          onPageStarted: (String url) {
            setState(() {
              _isLoading = true;
            });
            _fadeAnimationController?.reset();
          },
          onNavigationRequest: (NavigationRequest request) async {
            var uri = Uri.parse(request.url);

            if (await widget.login.isRedirect(uri)) {
              if (!mounted) return NavigationDecision.prevent;
              setState(() => _completingLogin = true);

              try {
                final session = await widget.login.complete(
                  widget.platform,
                  uri,
                );
                await completeLogin(widget.data, session);

                if (!mounted) return NavigationDecision.prevent;

                if (mounted) {
                  final router = appRouter;
                  Navigator.of(context).pop();
                  // swapping the pages while the sheet is still closing trips a debug-only navigator assertion
                  unawaited(
                    Future<void>.delayed(
                      const Duration(milliseconds: 400),
                      () => router?.go('/home'),
                    ),
                  );
                }
              } catch (ex) {
                if (ex is Error) {
                  logger.shout(
                    "oauthredirect failed:",
                    ex.toString(),
                    ex.stackTrace,
                  );
                } else {
                  logger.shout("oauthredirect failed:", ex.toString());
                }
                appRouter?.go('/error', extra: ex.toString());
              }

              return NavigationDecision.prevent;
            }

            return NavigationDecision.navigate;
          },
        ),
      );
    unawaited(_loadStartUrl());
  }

  Future<void> _loadStartUrl() async {
    final loginUrl = await widget.login.startUrl(
      widget.platform,
      username: widget.username,
      institution: widget.institution,
    );
    logger.info('Using loginUrl: $loginUrl');

    final trimmed = loginUrl.toString().replaceFirst(RegExp(r'^https?://'), '');
    final parts = trimmed.split('/');
    if (!mounted) return;
    setState(() {
      _displayHost = parts.isNotEmpty ? parts.first : trimmed;
      _displayPath = parts.length > 1 ? '/${parts.sublist(1).join('/')}' : '';
    });
    await _webViewController.loadRequest(loginUrl);
  }

  @override
  void dispose() {
    _fadeAnimationController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final safePadding = mediaQuery.padding;

    return Material(
      color: appStyle.colors.background, //why was this card? :sob:
      child: Padding(
        padding: EdgeInsets.only(
          top: 61 + safePadding.top,
          left: 12,
          right: 12,
          bottom: safePadding.bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 2),
                  child: const DaveMascot.icon(width: 24, height: 24),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.data.l10n.runningInDomainBrowser,
                    style: appStyle.fonts.B_16R.copyWith(
                      color: appStyle.colors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: appStyle.colors.buttonSecondaryFill,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: appStyle.colors.shadowColor,
                          offset: const Offset(0, 1),
                          blurRadius: appStyle.colors.shadowBlur.toDouble(),
                        ),
                      ],
                    ),
                    child: Majesticon(
                      Majesticon.multiplySolid,
                      color: appStyle.colors.accent,
                      size: 16,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Stack(
                  children: [
                    WebViewWidget(
                      controller: _webViewController,
                      gestureRecognizers: {
                        Factory<OneSequenceGestureRecognizer>(
                          () => EagerGestureRecognizer(),
                        ),
                      },
                    ),
                    if (_fadeAnimationController != null &&
                        _fadeAnimation != null)
                      IgnorePointer(
                        ignoring: !_isLoading,
                        child: AnimatedBuilder(
                          animation: _fadeAnimationController!,
                          builder: (context, child) => AnimatedOpacity(
                            opacity: _isLoading
                                ? 1.0
                                : _fadeAnimationController!.isAnimating
                                ? _fadeAnimation!.value
                                : 0.0,
                            duration: const Duration(milliseconds: 300),
                            child: Container(
                              color: appStyle.colors.background,
                              child: Center(child: const DaveLoading()),
                            ),
                          ),
                        ),
                      ),
                    if (_completingLogin)
                      Container(
                        color: appStyle.colors.background,
                        child: Center(child: const DaveLoading()),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 42,
                    decoration: BoxDecoration(
                      color: appStyle.colors.card,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: RichText(
                          text: TextSpan(
                            text: _displayHost,
                            style: appStyle.fonts.B_14R.copyWith(
                              fontSize: 16,
                              color: appStyle.colors.textPrimary,
                            ),
                            children: [
                              TextSpan(
                                text: _displayPath,
                                style: appStyle.fonts.B_14R.copyWith(
                                  fontSize: 16,
                                  color:
                                      appStyle.colors.textTeritary ??
                                      appStyle.colors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: appStyle.colors.buttonSecondaryFill,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: appStyle.colors.shadowColor,
                        offset: const Offset(0, 1),
                        blurRadius: appStyle.colors.shadowBlur.toDouble(),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Image.asset(
                      "assets/icons/button/colorwheel.png",
                      width: 22,
                      height: 22,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: appStyle.colors.buttonSecondaryFill,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: appStyle.colors.shadowColor,
                        offset: const Offset(0, 1),
                        blurRadius: appStyle.colors.shadowBlur.toDouble(),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Majesticon(
                      Majesticon.chevronLeftLine,
                      color: appStyle.colors.buttonDisabledIcon,
                      size: 22,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: appStyle.colors.buttonSecondaryFill,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: appStyle.colors.shadowColor,
                        offset: const Offset(0, 1),
                        blurRadius: appStyle.colors.shadowBlur.toDouble(),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Majesticon(
                      Majesticon.menuLine,
                      color: appStyle.colors.buttonDisabledIcon,
                      size: 22,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
