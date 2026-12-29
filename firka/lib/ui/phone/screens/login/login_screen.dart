import 'dart:async';
import 'dart:math' as math;

import 'package:carousel_slider/carousel_slider.dart';
import 'package:firka/ui/theme/scroll_behavior.dart';
import 'package:firka/core/firka_bundle.dart';
import 'package:firka/app/app_state.dart';
import 'package:flutter/foundation.dart';
import 'package:firka/ui/phone/screens/themes/preview/theme_page_preview.dart';
import 'package:firka/ui/phone/screens/themes/preview/theme_preview_data.dart';
import 'package:firka/ui/phone/screens/themes/preview/theme_preview_pages.dart';
import 'package:firka/ui/phone/widgets/domain_browser_webview.dart';
import 'package:firka/ui/phone/widgets/start_login.dart';
import 'package:firka/ui/shared/firka_icon.dart';
import 'package:firka_common/ui/components/firka_icon_button.dart';
import 'package:go_router/go_router.dart';
import 'package:majesticons_flutter/majesticons_flutter.dart';
import 'package:firka/ui/shared/dave_mascot.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:vibration/vibration.dart';

import 'package:firka/core/bloc/theme_cubit.dart';
import 'package:firka/core/extensions.dart';
import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/core/settings/settings_schema.dart';
import 'package:firka/core/state/firka_state.dart';
import 'package:firka/core/image_preloader.dart';
import 'package:firka/ui/theme/style.dart';

class LoginScreen extends StatefulWidget {
  final AppInitialization data;
  const LoginScreen(this.data, {super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends FirkaState<LoginScreen> {
  bool _preloadDone = false;
  late final _preview = ThemePreviewData.build();

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _preloadImages();
  }

  Future<void> _showMockModeDialog() async {
    final wasEnabled = Settings.mockBackendEnabled.value;
    final urlController = TextEditingController(
      text: Settings.mockBackendUrl.value,
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: appStyle.colors.card,
          title: Text(
            wasEnabled ? 'Disable mock mode?' : 'Enable mock mode?',
            style: appStyle.fonts.H_16px.copyWith(
              color: appStyle.colors.textPrimary,
            ),
          ),
          content: wasEnabled
              ? Text(
                  'Logging in will go back to the real e-Kréta service.',
                  style: appStyle.fonts.B_14R.apply(
                    color: appStyle.colors.textSecondary,
                  ),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Logging in will talk to this mock kréta server instead of the real e-Kréta service. Use the mock API\'s IP, not localhost.',
                      style: appStyle.fonts.B_14R.apply(
                        color: appStyle.colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: urlController,
                      autofocus: true,
                      style: appStyle.fonts.B_14R.apply(
                        color: appStyle.colors.textPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: 'http://10.0.0.144:8090',
                        hintStyle: appStyle.fonts.B_14R.apply(
                          color: appStyle.colors.textTertiary,
                        ),
                      ),
                    ),
                  ],
                ),
          actions: [
            TextButton(
              child: Text(
                'Cancel',
                style: appStyle.fonts.B_14R.apply(
                  color: appStyle.colors.textSecondary,
                ),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(false),
            ),
            TextButton(
              child: Text(
                wasEnabled ? 'Disable' : 'Enable',
                style: appStyle.fonts.B_14R.apply(
                  color: appStyle.colors.accent,
                ),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    if (!wasEnabled) {
      await Settings.mockBackendUrl.set(urlController.text.trim());
    }
    await Settings.mockBackendEnabled.set(!wasEnabled);
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _preloadImages() async {
    final imagePaths = ["assets/images/logos/colored_logo.webp"];
    try {
      await ImagePreloader.preloadMultipleAssets(FirkaBundle(), imagePaths);
      setState(() {
        _preloadDone = true;
      });
    } catch (e) {
      logger.shout('LoginScreen: Error preloading images: $e');
      setState(() {
        _preloadDone = true;
      });
    }
  }

  Widget _buildLoginButton() {
    return InkWell(
      onTap: () => startLogin(context, widget.data),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        height: 48,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: ShapeDecoration(
          color: appStyle.colors.accent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          shadows: [
            BoxShadow(
              color: appStyle.colors.textPrimary.withAlpha(13),
              blurRadius: 2,
              offset: const Offset(0, 1),
              spreadRadius: 0,
            ),
          ],
        ),
        child: Center(
          child: Text(
            widget.data.l10n.loginBtn,
            textAlign: TextAlign.center,
            style: appStyle.fonts.H_16px.copyWith(
              color: appStyle.colors.textPrimaryLight,
              fontVariations: const [FontVariation("wght", 800)],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogin() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (Settings.mockBackendEnabled.value) ...[
          Text(
            'Mock mode, will connect to: ${Settings.mockBackendUrl.value.isEmpty ? "(not set, long-press the logo to disable then enable again and fill in the URL)" : Settings.mockBackendUrl.value}',
            textAlign: TextAlign.center,
            style: appStyle.fonts.B_12R.copyWith(
              color: appStyle.colors.textTertiary,
            ),
          ),
          const SizedBox(height: 8),
        ],
        _buildLoginButton(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_preloadDone) {
      return MaterialApp(
        scrollBehavior: const FirkaScrollBehavior(),
        home: Scaffold(
          backgroundColor: appStyle.colors.background,
          body: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SizedBox(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [SizedBox(), DaveLoading(), SizedBox()],
              ),
              SizedBox(),
            ],
          ),
        ),
      );
    }

    // appStyle is a plain global, this rebuilds the screen when it changes
    context.watch<ThemeCubit>();

    final [home, grades, timetable, ...] = buildThemePreviewCarouselItems(
      data: widget.data,
      preview: _preview,
      style: appStyle,
      margin: EdgeInsets.zero,
    );
    final fadeColor =
        appStyle.colors.backgroundGradient?.last ?? appStyle.colors.background;

    // Text sits 24 in from the edges, the buttons 16
    const paddingWidthHorizontal = 24.0;

    List<Map<String, Object>> slides = [
      {
        'title': widget.data.l10n.title1,
        'subtitle': widget.data.l10n.subtitle1,
        'picture': home,
        'background': 'assets/images/carousel/slide1_background.webp',
        'foreground': '',
        'rotation': 180.00,
        'scale': 1.5,
        'x': 0.00,
        'y': 150.00,
      },
      {
        'title': widget.data.l10n.title2,
        'subtitle': widget.data.l10n.subtitle2,
        'picture': grades,
        'background': 'assets/images/carousel/slide2_background.webp',
        'foreground': '',
        'rotation': 180.00,
        'scale': 1.55,
        'x': 10.00,
        'y': 160.00,
      },
      {
        'title': widget.data.l10n.title3,
        'subtitle': widget.data.l10n.subtitle3,
        'picture': timetable,
        'background': '',
        'foreground': 'assets/images/carousel/slide3_foreground.webp',
        'rotation': 180.0,
        'scale': 0.8,
        'x': 0.00,
        'y': 25.00,
      },
      {
        'title': widget.data.l10n.title4,
        'subtitle': widget.data.l10n.subtitle4,
        'background': 'assets/images/carousel/slide4_background.webp',
        'foreground': '',
        'rotation': 180.00,
        'scale': 1.35,
        'x': -5.00,
        'y': 80.00,
        'cards': true,
      },
    ];

    return MaterialApp(
      scrollBehavior: const FirkaScrollBehavior(),
      home: Scaffold(
        backgroundColor: appStyle.colors.background,
        body: Container(
          decoration: BoxDecoration(
            gradient: appStyle.colors.backgroundLinearGradient,
          ),
          child: SafeArea(
            child: Stack(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 10),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: paddingWidthHorizontal,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          GestureDetector(
                            onLongPress: _showMockModeDialog,
                            behavior: HitTestBehavior.opaque,
                            child: Padding(
                              padding: EdgeInsets.zero,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 32,
                                    height: 32,
                                    clipBehavior: Clip.antiAlias,
                                    decoration: ShapeDecoration(
                                      image: DecorationImage(
                                        image: PreloadedImageProvider(
                                          DefaultAssetBundle.of(context),
                                          'assets/images/logos/colored_logo.webp',
                                        ),
                                        fit: BoxFit.cover,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Firka Napló',
                                    style: appStyle.fonts.H_18px.copyWith(
                                      color: appStyle.colors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          FirkaIconButton(
                            onTap: () => context.push('/settings'),
                            child: FirkaIconWidget(
                              FirkaIconType.majesticons,
                              Majesticon.settingsCogSolid,
                              size: 20.0,
                              color: appStyle.colors.accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Expanded(
                      child: CarouselSlider.builder(
                        itemCount: slides.length,
                        itemBuilder: (context, index, realIndex) {
                          final isCards = slides[index]['cards'] == true;

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsetsGeometry.symmetric(
                                  horizontal: paddingWidthHorizontal,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  children: [
                                    Text(
                                      slides[index]['title']! as String,
                                      style: appStyle.fonts.H_18px.copyWith(
                                        color: appStyle.colors.textPrimary,
                                      ),
                                      softWrap: true,
                                      overflow: TextOverflow.visible,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      slides[index]['subtitle']! as String,
                                      style: appStyle.fonts.B_14R.copyWith(
                                        color: appStyle.colors.textSecondary,
                                      ),
                                      softWrap: true,
                                      overflow: TextOverflow.visible,
                                    ),
                                  ],
                                ),
                              ),
                              if (isCards)
                                Expanded(
                                  child: Stack(
                                    children: [
                                      if ((slides[index]['background'] ?? '')
                                          .toString()
                                          .isNotEmpty)
                                        ClipRect(
                                          clipper: ImageClipper(
                                            MediaQuery.of(context),
                                          ),
                                          child: Transform.rotate(
                                            angle:
                                                -math.pi /
                                                (slides[index]['rotation']!
                                                    as double),
                                            child: Transform.translate(
                                              offset: Offset(
                                                slides[index]['x'] as double,
                                                slides[index]['y'] as double,
                                              ),
                                              child: SizedBox(
                                                width: MediaQuery.of(
                                                  context,
                                                ).size.width,
                                                child: Transform.scale(
                                                  scale:
                                                      slides[index]['scale']
                                                          as double,
                                                  child: Image.asset(
                                                    slides[index]['background']!
                                                        as String,
                                                    bundle:
                                                        DefaultAssetBundle.of(
                                                          context,
                                                        ),
                                                    color:
                                                        appStyle.colors.accent,
                                                    fit: BoxFit.contain,
                                                    width: double.infinity,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                        ),
                                        child: LayoutBuilder(
                                          builder: (ctx, constraints) =>
                                              _FloatingCardsSlide(
                                                width: constraints.maxWidth,
                                                height: constraints.maxHeight,
                                                topPadding: 30,
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                Stack(
                                  children: [
                                    if ((slides[index]['background'] ?? '')
                                        .toString()
                                        .isNotEmpty)
                                      ClipRect(
                                        clipper: ImageClipper(
                                          MediaQuery.of(context),
                                        ),
                                        child: Transform.rotate(
                                          angle:
                                              -math.pi /
                                              (slides[index]['rotation']!
                                                  as double),
                                          child: Transform.translate(
                                            offset: Offset(
                                              slides[index]['x'] as double,
                                              slides[index]['y'] as double,
                                            ),
                                            child: SizedBox(
                                              width: MediaQuery.of(
                                                context,
                                              ).size.width,
                                              child: Transform.scale(
                                                scale:
                                                    slides[index]['scale']
                                                        as double,
                                                child: Image.asset(
                                                  slides[index]['background']!
                                                      as String,
                                                  bundle: DefaultAssetBundle.of(
                                                    context,
                                                  ),
                                                  color: appStyle.colors.accent,
                                                  fit: BoxFit.contain,
                                                  width: double.infinity,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    Column(
                                      children: [
                                        const SizedBox(height: 73),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            // 10 padding each side
                                            // LayoutBuilder receives the inset width so the physics walls match the edges
                                          ),
                                          child: SizedBox(
                                            width: MediaQuery.of(
                                              context,
                                            ).size.width,
                                            child: AspectRatio(
                                              aspectRatio:
                                                  ThemePagePreview.designWidth /
                                                  ThemePagePreview.designHeight,
                                              child:
                                                  slides[index]['picture']!
                                                      as Widget,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if ((slides[index]['foreground'] ?? '')
                                        .toString()
                                        .isNotEmpty)
                                      SizedBox(
                                        width: MediaQuery.of(
                                          context,
                                        ).size.width,
                                        child: ClipRect(
                                          clipBehavior: Clip.none,
                                          child: Transform.rotate(
                                            angle:
                                                -math.pi /
                                                (slides[index]['rotation']!
                                                    as double),
                                            child: Transform.translate(
                                              offset: Offset(
                                                slides[index]['x'] as double,
                                                slides[index]['y'] as double,
                                              ),
                                              child: Transform.scale(
                                                scale:
                                                    slides[index]['scale']
                                                        as double,
                                                child: Image.asset(
                                                  slides[index]['foreground']!
                                                      as String,
                                                  bundle: DefaultAssetBundle.of(
                                                    context,
                                                  ),
                                                  color: appStyle.colors.accent,
                                                  fit: BoxFit.cover,
                                                  width: MediaQuery.of(
                                                    context,
                                                  ).size.width,
                                                  alignment: Alignment.center,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                            ],
                          );
                        },
                        options: CarouselOptions(
                          height: double.infinity,
                          autoPlay: false,
                          autoPlayInterval: const Duration(milliseconds: 3000),
                          viewportFraction: 1.0,
                          enableInfiniteScroll: true,
                        ),
                      ),
                    ),
                  ],
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      width: double.infinity,
                      height: 200,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [fadeColor.withAlpha(0), fadeColor],
                          stops: const [0.0, 0.5],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                  ],
                ),
                Positioned(
                  bottom: 10,
                  left: 0,
                  right: 0,
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: _buildLogin(),
                      ),
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: () => showPrivacyPolicy(context, widget.data),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 6,
                          ),
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: widget.data.l10n.login_privacy_before,
                                ),
                                TextSpan(
                                  text: widget.data.l10n.login_privacy_link,
                                  style: TextStyle(
                                    color: appStyle.colors.textSecondary,
                                    decoration: TextDecoration.underline,
                                    decorationColor:
                                        appStyle.colors.textSecondary,
                                  ),
                                ),
                                TextSpan(
                                  text: widget.data.l10n.login_privacy_after,
                                ),
                              ],
                            ),
                            textAlign: TextAlign.center,
                            style: appStyle.fonts.B_14R.copyWith(
                              color: appStyle.colors.textTertiary,
                            ),
                          ),
                        ),
                      ),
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

//card config
class _CardConfig {
  final String asset;
  final Offset baseOffset;
  final double size;
  final double parallax;
  final double glide;
  final double aspect;

  const _CardConfig({
    required this.asset,
    required this.baseOffset,
    required this.size,
    required this.parallax,
    required this.glide,
    this.aspect = 0.72,
  });
}

//floating card part
class _FloatingCardsSlide extends StatefulWidget {
  final double width;
  final double height;
  final double topPadding;
  const _FloatingCardsSlide({
    required this.width,
    required this.height,
    this.topPadding = 0,
  });
  @override
  State<_FloatingCardsSlide> createState() => _FloatingCardsSlideState();
}

class _FloatingCardsSlideState extends State<_FloatingCardsSlide>
    with SingleTickerProviderStateMixin {
  static const double _friction = 0.878;
  static const double _cardHeight =
      45; //not in pixels, idk what unit but it works :p
  // cap speeds so impacts stay tame
  static const double _maxSpeed = _cardHeight * 1.2;
  static const double _tiltForce = 0.05;
  static const double _bounceDamping = 0.45;
  static const double _collisionRestitution = 1.0;

  //minimum speed it has to go to trigger a vibration, so the phone doesn't turn into a bomb if the cards are touching
  static const double _vibrateSpeedThreshold = _maxSpeed * 0.09;

  static const List<_CardConfig> _cards = [
    _CardConfig(
      asset: 'assets/images/carousel/card1.svg',
      baseOffset: Offset(-100, -15),
      size: _cardHeight,
      parallax: 7.5,
      glide: 1.05,
      aspect: 4.48,
    ), // viewBox 215x48
    _CardConfig(
      asset: 'assets/images/carousel/card2.svg',
      baseOffset: Offset(-8, -35),
      size: _cardHeight,
      parallax: 9.0,
      glide: 1.12,
      aspect: 2.25,
    ), // viewBox 108x48
    _CardConfig(
      asset: 'assets/images/carousel/card3.svg',
      baseOffset: Offset(88, -5),
      size: _cardHeight,
      parallax: 7.0,
      glide: 1.0,
      aspect: 4.13,
    ), // viewBox 198x48
    _CardConfig(
      asset: 'assets/images/carousel/card4.svg',
      baseOffset: Offset(-60, 55),
      size: _cardHeight,
      parallax: 9.5,
      glide: 1.15,
      aspect: 2.25,
    ), // viewBox 108x48
    _CardConfig(
      asset: 'assets/images/carousel/card5.svg',
      baseOffset: Offset(52, 80),
      size: _cardHeight,
      parallax: 10.5,
      glide: 1.18,
      aspect: 3.02,
    ), // viewBox 145x48
    _CardConfig(
      asset: 'assets/images/carousel/card6.svg',
      baseOffset: Offset(128, 18),
      size: _cardHeight,
      parallax: 7.5,
      glide: 0.95,
      aspect: 5.63,
    ), // viewBox 270x48
    _CardConfig(
      asset: 'assets/images/carousel/card7.svg',
      baseOffset: Offset(-138, 22),
      size: _cardHeight,
      parallax: 8.5,
      glide: 1.05,
      aspect: 3.94,
    ), // viewBox 189x48
  ];

  late Ticker _ticker;
  List<String> _svgs = [];
  List<String> _themedSvgs = [];
  List<Offset> _positions = [];
  List<Offset> _velocities = [];

  Offset _tilt = Offset.zero;
  Offset? _baseline;
  StreamSubscription<AccelerometerEvent>? _accelerometerSub;
  Duration? _lastTick;
  AccelerometerEvent? _lastAccelEvent;

  double _sceneWidth = 0;
  double _sceneHeight = 0;

  //we needed a cooldown, so that again, the phone doesn't turn into a bomb  | EDIT: actually this was fixed by the minimum speed, so we don't need it anymore
  // DateTime? _lastVibration;

  Offset _clampVel(Offset v) => Offset(
    v.dx.clamp(-_maxSpeed, _maxSpeed),
    v.dy.clamp(-_maxSpeed, _maxSpeed),
  );

  void _maybeVibrate() {
    // final now = DateTime.now();
    // if (_lastVibration != null &&
    //     now.difference(_lastVibration!).inMilliseconds < 2) //first used 50 but it wasn't good enough, so now it's 2
    //   return;
    // _lastVibration = now;
    Vibration.vibrate(duration: 20);
  }

  @override
  void initState() {
    super.initState();

    _positions = _cards
        .map((c) => c.baseOffset + const Offset(0, 300))
        .toList();

    final rng = math.Random();
    _velocities = List.generate(_cards.length, (i) {
      final jitter = (rng.nextDouble() - 0.5) * 3.0;
      return Offset(jitter, -9.0 * _cards[i].glide);
    });

    _ticker = createTicker(_tick)..start();

    _accelerometerSub = accelerometerEventStream(
      samplingPeriod: SensorInterval.gameInterval,
    ).listen(_handleTilt, onError: (_) {});

    _loadCards();
  }

  @override
  void didUpdateWidget(_FloatingCardsSlide oldWidget) {
    super.didUpdateWidget(oldWidget);
    _themeCards();
  }

  Future<void> _loadCards() async {
    final bundle = FirkaBundle();
    _svgs = await Future.wait(_cards.map((c) => bundle.loadString(c.asset)));
    if (mounted) setState(_themeCards);
  }

  /// The svgs are drawn in the light Firka colors, flutter_svg can only tint a
  /// whole picture, so the three colors are swapped in the source.
  void _themeCards() {
    String hex(Color color) => color.toHexSetting().replaceFirst('0x', '#');

    final card = hex(appStyle.colors.card);
    final accent = hex(appStyle.colors.accent);
    final text = hex(appStyle.colors.textPrimary);
    _themedSvgs = [
      for (final svg in _svgs)
        svg
            .replaceAll('#F3FBDE', card)
            .replaceAll('#A7DC22', accent)
            .replaceAll('#394C0A', text),
    ];
  }

  void _handleTilt(AccelerometerEvent event) {
    _lastAccelEvent = event;
    final raw = Offset(event.x, event.y);
    _baseline ??= raw;
    final rel = raw - _baseline!;
    _tilt = Offset(
      (_tilt.dx * 0.88 + rel.dx * 0.12).clamp(-6.5, 6.5),
      (_tilt.dy * 0.88 + rel.dy * 0.12).clamp(-6.5, 6.5),
    );
  }

  void _tick(Duration elapsed) {
    if (_positions.isEmpty || _velocities.isEmpty) return;
    if (_lastTick == null) {
      _lastTick = elapsed;
      return;
    }

    final dt = ((elapsed - _lastTick!).inMicroseconds / 16667.0).clamp(
      0.0,
      4.0,
    );
    _lastTick = elapsed;

    if (_sceneWidth == 0 || _sceneHeight == 0) return;

    bool collidedThisTick = false;
    bool wallHitThisTick = false;

    setState(() {
      final slope = Offset(-_tilt.dx, _tilt.dy);
      final n = _cards.length;

      //friction
      for (int i = 0; i < n; i++) {
        final card = _cards[i];
        _velocities[i] += slope * card.parallax * _tiltForce * dt;
        _velocities[i] *= math.pow(_friction, dt).toDouble();
        _velocities[i] = _clampVel(_velocities[i]);
        _positions[i] += _velocities[i] * dt;
      }

      // card to card collison and wall stuff
      //
      // running both together in a loop means that when card a is against a
      // wall and card b pushes into it, the wall clamp on the a card.
      // it goes back through the collision math wizard on the next loop,
      // so car b receives the correct reaction instead of having a mating session with card a.
      // five times is enough i think, more on slower end devices might cause issues idk tho
      final double halfW = _sceneWidth / 2;
      final double halfH = _sceneHeight / 2;

      for (int iter = 0; iter < 5; iter++) {
        //here's the card to card magic, meow i'm going crazy :3
        for (int i = 0; i < n - 1; i++) {
          for (int j = i + 1; j < n; j++) {
            final wi = _cards[i].size * _cards[i].aspect;
            final wj = _cards[j].size * _cards[j].aspect;
            final hi = _cards[i].size;
            final hj = _cards[j].size;

            final pi = _positions[i];
            final pj = _positions[j];

            final overlapX = (wi + wj) / 2 - (pj.dx - pi.dx).abs();
            final overlapY = (hi + hj) / 2 - (pj.dy - pi.dy).abs();

            if (overlapX > 0 && overlapY > 0) {
              if (overlapX < overlapY) {
                final sign = pj.dx > pi.dx ? 1.0 : -1.0;
                _positions[i] = Offset(pi.dx - sign * overlapX / 2, pi.dy);
                _positions[j] = Offset(pj.dx + sign * overlapX / 2, pj.dy);

                final viX = _velocities[i].dx;
                final vjX = _velocities[j].dx;
                if ((viX - vjX) * sign > 0) {
                  final impulse = (viX - vjX) * _collisionRestitution;
                  _velocities[i] = _clampVel(
                    Offset(_velocities[i].dx - impulse, _velocities[i].dy),
                  );
                  _velocities[j] = _clampVel(
                    Offset(_velocities[j].dx + impulse, _velocities[j].dy),
                  );
                  if ((viX - vjX).abs() > _vibrateSpeedThreshold) {
                    collidedThisTick = true;
                  }
                }
              } else {
                final sign = pj.dy > pi.dy ? 1.0 : -1.0;
                _positions[i] = Offset(pi.dx, pi.dy - sign * overlapY / 2);
                _positions[j] = Offset(pj.dx, pj.dy + sign * overlapY / 2);

                final viY = _velocities[i].dy;
                final vjY = _velocities[j].dy;
                if ((viY - vjY) * sign > 0) {
                  final impulse = (viY - vjY) * _collisionRestitution;
                  _velocities[i] = _clampVel(
                    Offset(_velocities[i].dx, _velocities[i].dy - impulse),
                  );
                  _velocities[j] = _clampVel(
                    Offset(_velocities[j].dx, _velocities[j].dy + impulse),
                  );
                  if ((viY - vjY).abs() > _vibrateSpeedThreshold) {
                    collidedThisTick = true;
                  }
                }
              }
            }
          }
        }

        // wall collision, runs every loop, explained before
        // feeds back into the next collision loop.
        for (int i = 0; i < n; i++) {
          final card = _cards[i];
          final double cardW = card.size * card.aspect;
          final double cardH = card.size;

          final double minX = -halfW + cardW / 2;
          final double maxX = halfW - cardW / 2;
          final double minY = -halfH + cardH / 2;
          final double maxY = halfH - cardH / 2;

          Offset pos = _positions[i];
          double vx = _velocities[i].dx;
          double vy = _velocities[i].dy;

          // capture incoming velocity components before any bounce damping
          final double preVx = vx;
          final double preVy = vy;
          double impactSpeed = 0.0; // normal to the wall

          bool hit = false;

          if (pos.dx < minX) {
            pos = Offset(minX, pos.dy);
            vx = vx.abs() * _bounceDamping;
            impactSpeed = math.max(impactSpeed, preVx.abs());
            hit = true;
          } else if (pos.dx > maxX) {
            pos = Offset(maxX, pos.dy);
            vx = -vx.abs() * _bounceDamping;
            impactSpeed = math.max(impactSpeed, preVx.abs());
            hit = true;
          }

          if (pos.dy < minY) {
            pos = Offset(pos.dx, minY);
            vy = vy.abs() * _bounceDamping;
            impactSpeed = math.max(impactSpeed, preVy.abs());
            hit = true;
          } else if (pos.dy > maxY) {
            pos = Offset(pos.dx, maxY);
            vy = -vy.abs() * _bounceDamping;
            impactSpeed = math.max(impactSpeed, preVy.abs());
            hit = true;
          }

          _velocities[i] = _clampVel(Offset(vx, vy));
          _positions[i] = pos;

          // vibrate only when the component toward the wall exceeded threshold
          if (hit && impactSpeed > _vibrateSpeedThreshold) {
            wallHitThisTick = true;
          }
        }
      }
    });

    // vibration on collisions (card-card or walls)
    if (collidedThisTick || wallHitThisTick) _maybeVibrate();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _accelerometerSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double totalHeight = widget.height;
    _sceneWidth = widget.width;
    _sceneHeight = math.max(0, totalHeight - widget.topPadding);

    final Offset center = Offset(
      _sceneWidth / 2,
      widget.topPadding + _sceneHeight / 2,
    );

    return SizedBox(
      width: _sceneWidth,
      height: totalHeight,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          //background rectangle
          Positioned(
            left: 0,
            right: 0,
            top: widget.topPadding,
            bottom: 0,
            child: Container(
              decoration: BoxDecoration(
                color: appStyle.colors.buttonSecondaryFill, //button color xdddd
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(32),
                  topRight: Radius.circular(32),
                ),
              ),
            ),
          ),
          ...List.generate(_themedSvgs.length, (i) {
            final card = _cards[i];
            final double cardWidth = card.size * card.aspect;
            final double cardHeight = card.size;
            final Offset pos =
                center + _positions[i] - Offset(cardWidth / 2, cardHeight / 2);
            return Positioned(
              left: pos.dx,
              top: pos.dy,
              width: cardWidth,
              height: cardHeight,
              child: SvgPicture.string(
                _themedSvgs[i],
                width: cardWidth,
                height: cardHeight,
                fit: BoxFit.contain,
              ),
            );
          }),
          if (kDebugMode) _buildDebugOverlay(center),
        ],
      ),
    );
  }

  Widget _buildDebugOverlay(Offset center) {
    final firstPos = _positions.isNotEmpty ? _positions.first : Offset.zero;
    final firstVel = _velocities.isNotEmpty ? _velocities.first : Offset.zero;
    final accel = _lastAccelEvent;
    final speed = firstVel.distance;

    String formatOffset(Offset o) =>
        '(${o.dx.toStringAsFixed(2)}, ${o.dy.toStringAsFixed(2)})';

    return Positioned(
      left: 12,
      top: 12,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(10),
        ),
        width: math.min(260, _sceneWidth - 24),
        child: DefaultTextStyle(
          style: appStyle.fonts.B_12R.copyWith(
            color: Colors.white,
            height: 1.25,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Sim Debug'),
              const SizedBox(height: 4),
              Text('tilt: ${formatOffset(_tilt)}'),
              if (accel != null)
                Text(
                  'accel: (${accel.x.toStringAsFixed(2)}, ${accel.y.toStringAsFixed(2)}, ${accel.z.toStringAsFixed(2)})',
                ),
              Text('baseline set: ${_baseline != null}'),
              Text(
                'scene: ${_sceneWidth.toStringAsFixed(0)} x ${_sceneHeight.toStringAsFixed(0)}',
              ),
              Text('center: ${formatOffset(center)}'),
              Text('card[0] pos: ${formatOffset(firstPos)}'),
              Text(
                'card[0] vel: ${formatOffset(firstVel)} | |v|=${speed.toStringAsFixed(2)}',
              ),
              Text('cards: ${_cards.length}'),
            ],
          ),
        ),
      ),
    );
  }
}

// this sucks :3
class ImageClipper extends CustomClipper<Rect> {
  final MediaQueryData _mediaQuery;
  ImageClipper(this._mediaQuery);

  @override
  Rect getClip(Size size) {
    return Rect.fromLTWH(
      0,
      -70,
      _mediaQuery.size.width,
      _mediaQuery.size.height,
    );
  }

  @override
  bool shouldReclip(covariant CustomClipper<Rect> oldClipper) => false;
}
