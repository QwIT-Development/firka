import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:firka/app/app_state.dart';
import 'package:firka/core/feedback_report.dart';
import 'package:firka/core/state/firka_state.dart';
import 'package:firka/ui/components/firka_icon_button.dart';
import 'package:firka/ui/phone/screens/settings/settings_toggle.dart';
import 'package:firka/ui/shared/dave_mascot.dart';
import 'package:firka/ui/shared/firka_icon.dart';
import 'package:firka/ui/theme/style.dart';
import 'package:firka_common/ui/components/firka_card.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:majesticons_flutter/majesticons_flutter.dart';

const _feedbackUrl = 'https://api.firka.app/v1/contact';
const _maxImages = 5;
const _maxImageBytes = 5 * 1024 * 1024;
const _maxImagesTotalBytes = 8 * 1024 * 1024;
final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

class _Picture {
  final String name;
  final Uint8List bytes;

  const _Picture(this.name, this.bytes);
}

class FeedbackScreen extends StatefulWidget {
  final AppInitialization data;

  /// the error the person is reporting, when they come from the error page
  final String? error;

  const FeedbackScreen(this.data, {this.error, super.key});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends FirkaState<FeedbackScreen> {
  final _email = TextEditingController();
  final _message = TextEditingController();
  final _emailFocus = FocusNode();
  final _messageFocus = FocusNode();
  final _pictures = <_Picture>[];
  late bool _attachLogs = widget.error != null;
  String? _emailError;
  String? _messageError;
  String? _pictureError;
  String? _sendError;
  bool _sending = false;
  bool _sent = false;

  Future<void> _pickPictures() async {
    final l10n = widget.data.l10n;
    final room = _maxImages - _pictures.length;
    if (room <= 0) return;

    try {
      // on android this is the system photo picker, it needs no permission
      final picker = ImagePicker();
      final List<XFile> picked;
      if (room == 1) {
        final one = await picker.pickImage(
          source: ImageSource.gallery,
          maxWidth: 2000,
          maxHeight: 2000,
          imageQuality: 85,
        );
        picked = one == null ? [] : [one];
      } else {
        picked = await picker.pickMultiImage(
          maxWidth: 2000,
          maxHeight: 2000,
          imageQuality: 85,
          limit: room,
        );
      }

      String? problem;
      var total = _pictures.fold<int>(0, (sum, p) => sum + p.bytes.length);
      final added = <_Picture>[];
      for (final file in picked) {
        final bytes = await file.readAsBytes();
        if (bytes.length > _maxImageBytes) {
          problem = l10n.fb_err_image_big;
        } else if (total + bytes.length > _maxImagesTotalBytes) {
          problem = l10n.fb_err_images_total;
        } else {
          total += bytes.length;
          added.add(_Picture(file.name, bytes));
        }
      }
      if (!mounted) return;
      setState(() {
        _pictures.addAll(added);
        _pictureError = problem;
      });
    } catch (e) {
      logger.warning('[Feedback] picking pictures failed: $e');
    }
  }

  Future<void> _send() async {
    if (_sending) return;
    final l10n = widget.data.l10n;
    final email = _email.text.trim();
    final message = _message.text.trim();

    // only the message is needed, an e-mail address just lets us answer
    final emailError = email.isNotEmpty && !_emailPattern.hasMatch(email)
        ? l10n.fb_err_email_invalid
        : null;
    final messageError = message.isEmpty ? l10n.fb_err_message_empty : null;
    setState(() {
      _emailError = emailError;
      _messageError = messageError;
      _sendError = null;
    });
    if (messageError != null || emailError != null) {
      (messageError != null ? _messageFocus : _emailFocus).requestFocus();
      return;
    }

    setState(() => _sending = true);
    try {
      final logs = _attachLogs
          ? await collectFeedbackLogs(widget.data.appDir, error: widget.error)
          : null;
      final info = widget.data.packageInfo;
      final device = widget.data.devInfo;
      final res = await dio.post(
        _feedbackUrl,
        data: {
          'email': email,
          'message': message,
          'source': 'app',
          'app_version': '${info.version}+${info.buildNumber}',
          'platform':
              'Android ${device.versionRelease} '
              '(API ${device.versionSdkInt}), ${device.model}',
          'logs': ?logs,
          'images': [
            for (final picture in _pictures)
              {'name': picture.name, 'data': base64Encode(picture.bytes)},
          ],
        },
        options: Options(
          contentType: Headers.jsonContentType,
          sendTimeout: const Duration(seconds: 40),
          receiveTimeout: const Duration(seconds: 40),
        ),
      );
      if (!mounted) return;
      final status = res.statusCode ?? 0;
      if (status >= 200 && status < 300) {
        setState(() => _sent = true);
      } else {
        final data = res.data;
        setState(
          () => _sendError = data is Map && data['error'] is String
              ? data['error'] as String
              : l10n.fb_err_send,
        );
      }
    } catch (e) {
      logger.warning('[Feedback] sending failed: $e');
      if (mounted) setState(() => _sendError = l10n.fb_err_send);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.data.l10n;
    if (_sent) return _sentPage();
    return Scaffold(
      backgroundColor: appStyle.colors.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _backButton(),
                    const SizedBox(height: 8),
                    ..._formContent(),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: _primaryButton(
                _sending ? l10n.fb_sending : l10n.fb_send,
                _sending ? null : _send,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _backButton() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _close,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 8, 16, 8),
        child: Row(
          children: [
            Transform.translate(
              offset: const Offset(-4, 0),
              child: FirkaIconWidget(
                FirkaIconType.majesticons,
                Majesticon.chevronLeftLine,
                color: appStyle.colors.textSecondary,
              ),
            ),
            Transform.translate(
              offset: const Offset(-4, 1),
              child: Text(
                widget.data.l10n.s_feedback,
                style: appStyle.fonts.H_H2.apply(
                  color: appStyle.colors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// the same button as on the error screen, with the dark text every lime button has
  Widget _primaryButton(String text, VoidCallback? onPressed) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        foregroundColor: appStyle.colors.textPrimaryLight,
        backgroundColor: appStyle.colors.accent,
        disabledForegroundColor: appStyle.colors.textPrimaryLight,
        disabledBackgroundColor: appStyle.colors.accent.withValues(alpha: 0.6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 1,
        shadowColor: appStyle.colors.shadowColor,
        minimumSize: Size.fromHeight(48),
      ),
      child: Text(
        text,
        style: appStyle.fonts.H_18px.copyWith(
          fontWeight: FontWeight.w700,
          color: appStyle.colors.textPrimaryLight,
        ),
      ),
    );
  }

  /// laid out like the error screen: the mascot, two lines, the button at the bottom
  Widget _sentPage() {
    final l10n = widget.data.l10n;
    return Scaffold(
      backgroundColor: appStyle.colors.background,
      body: Padding(
        padding: const EdgeInsets.symmetric(vertical: 64, horizontal: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              children: [
                SizedBox(height: 48),
                const DaveMascot.icon(width: 50, height: 50),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 24,
                    horizontal: 32,
                  ),
                  child: Text(
                    l10n.fb_sent_title,
                    style: appStyle.fonts.H_H2.copyWith(
                      color: appStyle.colors.textPrimary,
                      fontSize: 24,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Text(
                    // without an address nobody can be answered
                    _email.text.trim().isEmpty
                        ? l10n.fb_sent_no_reply
                        : l10n.fb_sent,
                    style: appStyle.fonts.B_14R.copyWith(
                      color: appStyle.colors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
            _primaryButton(l10n.okay, _close),
          ],
        ),
      ),
    );
  }

  List<Widget> _formContent() {
    final l10n = widget.data.l10n;
    return [
      Text(
        l10n.fb_intro,
        style: appStyle.fonts.B_16R.apply(color: appStyle.colors.textSecondary),
      ),
      const SizedBox(height: 20),
      _field(
        hint: l10n.fb_message,
        controller: _message,
        focus: _messageFocus,
        error: _messageError,
        keyboardType: TextInputType.multiline,
        maxLength: 5000,
        minLines: 6,
        maxLines: 10,
        onChanged: () => _messageError = null,
      ),
      const SizedBox(height: 16),
      _picturesSection(),
      const SizedBox(height: 16),
      _field(
        hint: l10n.fb_email,
        controller: _email,
        focus: _emailFocus,
        error: _emailError,
        keyboardType: TextInputType.emailAddress,
        maxLength: 254,
        onChanged: () => _emailError = null,
      ),
      const SizedBox(height: 16),
      _logsCard(),
      if (_sendError != null) ...[
        const SizedBox(height: 16),
        Text(
          _sendError!,
          style: appStyle.fonts.B_14R.apply(color: appStyle.colors.errorText),
        ),
      ],
    ];
  }

  Widget _field({
    required String hint,
    required TextEditingController controller,
    required FocusNode focus,
    required String? error,
    required TextInputType keyboardType,
    required int maxLength,
    required VoidCallback onChanged,
    int minLines = 1,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FirkaCard.single(
          margin: EdgeInsets.zero,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          borderColor: error != null ? appStyle.colors.errorAccent : null,
          child: TextField(
            controller: controller,
            focusNode: focus,
            keyboardType: keyboardType,
            minLines: minLines,
            maxLines: maxLines,
            maxLength: maxLength,
            onChanged: (_) {
              if (error != null) setState(onChanged);
            },
            cursorColor: appStyle.colors.accent,
            style: appStyle.fonts.B_16R.apply(
              color: appStyle.colors.textPrimary,
            ),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: appStyle.fonts.B_16R.apply(
                color: appStyle.colors.textTertiary,
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              counterText: '',
            ),
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: 6),
          Text(
            error,
            style: appStyle.fonts.B_14R.apply(color: appStyle.colors.errorText),
          ),
        ],
      ],
    );
  }

  Widget _picturesSection() {
    final l10n = widget.data.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < _pictures.length; i++) _thumbnail(i),
            if (_pictures.length < _maxImages)
              Semantics(
                button: true,
                label: l10n.fb_add_images,
                child: GestureDetector(
                  onTap: _pickPictures,
                  child: FirkaCard.single(
                    margin: EdgeInsets.zero,
                    width: 72,
                    height: 72,
                    child: Center(
                      child: FirkaIconWidget(
                        FirkaIconType.majesticons,
                        Majesticon.imageLine,
                        color: appStyle.colors.accent,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          _pictureError ?? l10n.fb_images_hint,
          style: appStyle.fonts.B_14R.apply(
            color: _pictureError != null
                ? appStyle.colors.errorText
                : appStyle.colors.textTertiary,
          ),
        ),
      ],
    );
  }

  Widget _thumbnail(int index) {
    return SizedBox(
      width: 72,
      height: 72,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.memory(
                _pictures[index].bytes,
                fit: BoxFit.cover,
                cacheWidth: 216,
              ),
            ),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: Semantics(
              button: true,
              label: widget.data.l10n.fb_remove_image,
              child: FirkaIconButton(
                onTap: () => setState(() {
                  _pictures.removeAt(index);
                  _pictureError = null;
                }),
                child: FirkaIconWidget(
                  FirkaIconType.majesticons,
                  Majesticon.closeLine,
                  color: appStyle.colors.textSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _logsCard() {
    final l10n = widget.data.l10n;
    return FirkaCard.single(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.fb_attach_logs,
                  style: appStyle.fonts.B_16SB.apply(
                    color: appStyle.colors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SettingsToggle(
                value: _attachLogs,
                onChanged: (value) => setState(() => _attachLogs = value),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            l10n.fb_attach_logs_desc,
            style: appStyle.fonts.B_14R.apply(
              color: appStyle.colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _email.dispose();
    _message.dispose();
    _emailFocus.dispose();
    _messageFocus.dispose();
    super.dispose();
  }
}
