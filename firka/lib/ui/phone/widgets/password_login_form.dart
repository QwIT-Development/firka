import 'dart:async';

import 'package:firka/api/login_finish.dart';
import 'package:firka/app/app_state.dart';
import 'package:firka/core/state/firka_state.dart';
import 'package:firka/ui/shared/dave_mascot.dart';
import 'package:firka/ui/theme/style.dart';
import 'package:firka_api/firka_api.dart';
import 'package:flutter/material.dart';

class PasswordLoginForm extends StatefulWidget {
  final AppInitialization data;
  final PasswordLogin login;

  /// The [LoginPlatform] leaf to log in on
  final String platform;

  const PasswordLoginForm(
    this.data, {
    required this.login,
    required this.platform,
    super.key,
  });

  @override
  State<PasswordLoginForm> createState() => _PasswordLoginFormState();
}

class _PasswordLoginFormState extends FirkaState<PasswordLoginForm> {
  final _usernameController = TextEditingController(text: 'student');
  final _passwordController = TextEditingController(text: 'student');
  bool _inProgress = false;
  String? _error;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _inProgress = true;
      _error = null;
    });

    try {
      final session = await widget.login.login(
        widget.platform,
        _usernameController.text,
        _passwordController.text,
      );
      await completeLogin(widget.data, session);
      if (!mounted) return;
      final router = appRouter;
      Navigator.of(context).pop();
      // swapping the pages while the sheet is still closing trips a debug-only navigator assertion
      unawaited(
        Future<void>.delayed(
          const Duration(milliseconds: 400),
          () => router?.go('/home'),
        ),
      );
    } catch (ex) {
      if (!mounted) return;
      setState(() {
        _error = ex.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _inProgress = false;
        });
      }
    }
  }

  Widget _field(
    TextEditingController controller,
    String hint, {
    bool obscure = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: appStyle.colors.card,
        borderRadius: BorderRadius.circular(24),
      ),
      child: TextField(
        controller: controller,
        obscureText: obscure,
        textInputAction: TextInputAction.next,
        cursorColor: appStyle.colors.accent,
        style: appStyle.fonts.B_16R.apply(color: appStyle.colors.textPrimary),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: appStyle.fonts.B_16R.apply(
            color: appStyle.colors.textTertiary,
          ),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _field(_usernameController, 'Username'),
        const SizedBox(height: 8),
        _field(_passwordController, 'Password', obscure: true),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: appStyle.fonts.B_12R.copyWith(color: Colors.red),
          ),
        ],
        const SizedBox(height: 8),
        InkWell(
          onTap: _inProgress ? null : _submit,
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
            ),
            child: Center(
              child: _inProgress
                  ? const DaveLoading()
                  : Text(
                      widget.data.l10n.loginBtn,
                      textAlign: TextAlign.center,
                      style: appStyle.fonts.H_16px.copyWith(
                        color: appStyle.colors.textPrimaryLight,
                        fontVariations: const [FontVariation('wght', 800)],
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}
