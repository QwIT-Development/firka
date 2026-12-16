import 'dart:math';
import 'dart:typed_data';

import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:firka/core/demo_mode.dart';
import 'package:firka/app/app_state.dart';
import 'package:firka/core/profile_picture.dart';
import 'package:firka/core/settings/settings_repository.dart';
import 'package:firka/core/settings/settings_schema.dart';
import 'package:firka/core/state/firka_state.dart';
import 'package:firka/ui/components/firka_icon_button.dart';
import 'package:firka/ui/components/firka_popup.dart';
import 'package:firka/ui/phone/screens/account/profile_crop_screen.dart';
import 'package:firka/ui/phone/screens/settings/settings_account_picker.dart';
import 'package:firka/ui/phone/screens/settings/settings_metrics.dart';
import 'package:firka/ui/shared/back_header.dart';
import 'package:firka/ui/shared/firka_icon.dart';
import 'package:firka/ui/theme/style.dart';
import 'package:firka_common/data/models/token_model.dart';
import 'package:firka_common/ui/components/firka_card.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:isar_community/isar.dart';
import 'package:majesticons_flutter/majesticons_flutter.dart';

/// The name the app shows for the user, their nickname when they set one.
String profileDisplayName(String kretaName) {
  final nick = Settings.profileNickname.value.trim();
  return shownName(nick.isEmpty ? kretaName : nick);
}

/// "Fiókod": who is logged in, their details and the eKRÉTA accounts.
class AccountScreen extends StatefulWidget {
  final AppInitialization data;

  /// Opened from the bottom bar, so it has no back arrow
  final bool tab;

  const AccountScreen(this.data, {this.tab = false, super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends FirkaState<AccountScreen> {
  List<TokenModel> _tokens = [];

  @override
  void initState() {
    super.initState();
    widget.data.isar.tokenModels.where().findAll().then((tokens) {
      if (mounted) setState(() => _tokens = tokens);
    });
  }

  Map<String, dynamic> get _claims {
    final token = Settings.getSelectedToken();
    if (token == null) return const {};
    try {
      return JWT.decode(token.idToken).payload as Map<String, dynamic>;
    } catch (_) {
      return const {};
    }
  }

  String get _kretaName =>
      widget.data.client?.cache.findStudentOrNull()?.name ??
      (_claims['name'] as String? ?? '');

  String get _role => switch (_claims['role']) {
    'Tanulo' => 'Tanuló',
    'Gondviselo' => 'Gondviselő',
    final String role => role,
    _ => '',
  };

  String get _school => shownPrivate(Settings.getSelectedToken()?.iss ?? '');

  @override
  Widget build(BuildContext context) {
    final l10n = widget.data.l10n;
    final subline = [_role, _school].where((s) => s.isNotEmpty).join(' • ');

    return Scaffold(
      backgroundColor: widget.tab
          ? Colors.transparent
          : appStyle.colors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 25, 20, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: BackHeader(l10n.s_your_account, back: !widget.tab),
                ),
                FirkaIconButton(
                  onTap: _editProfile,
                  child: FirkaIconWidget(
                    FirkaIconType.majesticons,
                    Majesticon.editPen2Solid,
                    size: 20,
                    color: appStyle.colors.accent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: _editProfile,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [
                  ProfileAvatar(
                    picture: widget.data.profilePicture,
                    name: profileDisplayName(_kretaName),
                    size: 64,
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 8,
                    children: [
                      Text(
                        profileDisplayName(_kretaName),
                        style: appStyle.fonts.H_H1.apply(
                          color: appStyle.colors.textPrimary,
                        ),
                      ),
                      if (subline.isNotEmpty)
                        Text(
                          subline,
                          style: appStyle.fonts.B_14R.apply(
                            color: appStyle.colors.textTertiary,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: _personalInfo,
              child: FirkaCard.single(
                height: 52,
                margin: EdgeInsets.zero,
                padding: settingsItemPadding,
                child: Row(
                  spacing: 12,
                  children: [
                    FirkaIconWidget(
                      FirkaIconType.majesticons,
                      Majesticon.tagSolid,
                      size: 24,
                      color: appStyle.colors.accent,
                    ),
                    Text(
                      l10n.s_acc_personal_info,
                      style: appStyle.fonts.B_16SB.apply(
                        color: appStyle.colors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              l10n.s_acc_kreta,
              style: appStyle.fonts.H_14px.apply(
                color: appStyle.colors.textPrimary,
              ),
            ),
            const SizedBox(height: settingsItemGap),
            SettingsAccountPickerView(
              data: widget.data,
              tokens: _tokens,
              setStateOuter: setState,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _personalInfo() async {
    final l10n = widget.data.l10n;
    final student = widget.data.client?.cache.findStudentOrNull();
    final rows = <(String, String)>[
      if (student != null)
        (
          l10n.s_profile_birthday,
          shownPrivate(
            DateFormat.yMMMMd(l10n.localeName).format(student.birthday),
          ),
        ),
      if (_school.isNotEmpty) ('eKRÉTA', _school),
    ];
    await showFirkaPopup<void>(
      context,
      icon: Majesticon.tagSolid,
      title: l10n.s_acc_personal_info,
      subtitle: shownName(_kretaName),
      children: [
        for (final (label, value) in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: FirkaCard(
              height: 52,
              margin: EdgeInsets.zero,
              padding: settingsItemPadding,
              left: [
                Text(
                  label,
                  style: appStyle.fonts.B_16SB.apply(
                    color: appStyle.colors.textPrimary,
                  ),
                ),
              ],
              right: [
                Text(
                  value,
                  style: appStyle.fonts.B_14R.apply(
                    color: appStyle.colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        Builder(
          builder: (context) => popupButton(
            label: l10n.cancel,
            color: appStyle.colors.buttonSecondaryFill,
            onTap: () => Navigator.of(context).pop(),
          ),
        ),
      ],
    );
  }

  Future<void> _editProfile() async {
    await showProfileEditSheet(context, widget.data, _kretaName);
    if (mounted) setState(() {});
  }
}

/// The user's photo, or their initial on the accent color without one.
class ProfileAvatar extends StatelessWidget {
  final Uint8List? picture;
  final String name;
  final double size;

  const ProfileAvatar({
    required this.picture,
    required this.name,
    required this.size,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: appStyle.colors.accent,
        image: picture == null
            ? null
            : DecorationImage(
                image: MemoryImage(picture!),
                fit: BoxFit.cover,
                filterQuality: FilterQuality.medium,
              ),
      ),
      child: picture != null
          ? null
          : Text(
              name.isEmpty ? '?' : name.characters.first.toUpperCase(),
              style: appStyle.fonts.H_H1.copyWith(
                color: appStyle.colors.textPrimaryLight,
                fontSize: size * 0.45,
              ),
            ),
    );
  }
}

/// "Profil személyre szabása": photo and the name the app greets with. The
/// changes only apply on save.
Future<void> showProfileEditSheet(
  BuildContext context,
  AppInitialization data,
  String kretaName,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: appStyle.colors.a15p,
    builder: (context) => Padding(
      // The name field stays above the keyboard
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: _ProfileEditSheet(data: data, kretaName: kretaName),
    ),
  );
}

class _ProfileEditSheet extends StatefulWidget {
  final AppInitialization data;
  final String kretaName;

  const _ProfileEditSheet({required this.data, required this.kretaName});

  @override
  State<_ProfileEditSheet> createState() => _ProfileEditSheetState();
}

class _ProfileEditSheetState extends State<_ProfileEditSheet> {
  late final _name = TextEditingController(
    text: profileDisplayName(widget.kretaName),
  );
  final _nameFocus = FocusNode();
  final _picker = ImagePicker();
  late Uint8List? _picture = widget.data.profilePicture;

  @override
  void dispose() {
    _name.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    await Settings.profileNickname.set(
      name.isEmpty || name == widget.kretaName ? '' : name,
    );
    if (_picture != widget.data.profilePicture) {
      await saveProfilePicture(widget.data, _picture);
    }
    if (mounted) Navigator.of(context).pop();
  }

  Widget _iconButton(Object icon, VoidCallback onTap) {
    return FirkaIconButton(
      onTap: onTap,
      child: FirkaIconWidget(
        FirkaIconType.majesticons,
        icon,
        size: 20,
        color: appStyle.colors.accent,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.data.l10n;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        20,
        18,
        20,
        max(40, MediaQuery.viewPaddingOf(context).bottom + 20),
      ),
      decoration: BoxDecoration(
        color: appStyle.colors.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: appStyle.colors.shadowColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            headingText(l10n.s_profile_edit),
            style: appStyle.fonts.H_H2.apply(
              color: appStyle.colors.textPrimary,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            spacing: 12,
            children: [
              _DashedOutline(
                radius: 40,
                padding: 4,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: ProfileAvatar(
                    key: ValueKey(_picture?.length),
                    picture: _picture,
                    name: _name.text,
                    size: 72,
                  ),
                ),
              ),
              Row(
                spacing: 8,
                children: [
                  _iconButton(Majesticon.editPen2Solid, () async {
                    final photo = await pickPhotoBytes(_picker);
                    if (photo == null || !mounted) return;
                    final bytes = await Navigator.of(context).push(
                      MaterialPageRoute<Uint8List>(
                        fullscreenDialog: true,
                        builder: (_) =>
                            ProfileCropScreen(data: widget.data, photo: photo),
                      ),
                    );
                    if (bytes != null && mounted) {
                      setState(() => _picture = bytes);
                    }
                  }),
                  _iconButton(
                    Majesticon.deleteBinSolid,
                    () => setState(() => _picture = null),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            spacing: 12,
            children: [
              Expanded(
                child: _DashedOutline(
                  radius: 16,
                  padding: 12,
                  child: TextField(
                    controller: _name,
                    focusNode: _nameFocus,
                    maxLines: 2,
                    minLines: 1,
                    onChanged: (_) => setState(() {}),
                    cursorColor: appStyle.colors.accent,
                    style: appStyle.fonts.H_H1
                        .apply(color: appStyle.colors.textPrimary)
                        .copyWith(height: 37 / 30),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
              ),
              Column(
                spacing: 8,
                children: [
                  _iconButton(
                    Majesticon.editPen2Solid,
                    () => _nameFocus.requestFocus(),
                  ),
                  // Deleting the name goes back to the one from KRÉTA
                  _iconButton(Majesticon.deleteBinSolid, () {
                    setState(() => _name.text = widget.kretaName);
                  }),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              pillButton(
                l10n.cancel,
                primary: false,
                onTap: () => Navigator.of(context).pop(),
              ),
              const Spacer(),
              pillButton(l10n.save, primary: true, onTap: _save),
            ],
          ),
        ],
      ),
    );
  }
}

/// The dashed accent outline of the design around [child].
class _DashedOutline extends StatelessWidget {
  final double radius;
  final double padding;
  final Widget child;

  const _DashedOutline({
    required this.radius,
    required this.padding,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: _DashedOutlinePainter(
        radius: radius,
        color: appStyle.colors.accent,
      ),
      child: Padding(padding: EdgeInsets.all(padding), child: child),
    );
  }
}

class _DashedOutlinePainter extends CustomPainter {
  static const _dash = 5.0;
  static const _gap = 5.0;

  final double radius;
  final Color color;

  const _DashedOutlinePainter({required this.radius, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(0.5),
          Radius.circular(radius),
        ),
      );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round
      ..color = color;
    for (final metric in outline.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += _dash + _gap) {
        canvas.drawPath(metric.extractPath(d, d + _dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedOutlinePainter old) =>
      old.radius != radius || old.color != color;
}
