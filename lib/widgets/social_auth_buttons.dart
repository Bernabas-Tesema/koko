import 'package:flutter/material.dart';
import 'package:koko_delivery/core/i18n/l10n.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:koko_delivery/core/theme/app_text.dart';
import 'package:provider/provider.dart';

import '../core/auth/social_sign_in.dart';
import '../core/navigation/role_home.dart';
import '../providers/app_providers.dart';

class SocialAuthButtons extends StatefulWidget {
  const SocialAuthButtons({super.key});

  @override
  State<SocialAuthButtons> createState() => _SocialAuthButtonsState();
}

class _SocialAuthButtonsState extends State<SocialAuthButtons> {
  static const Color _border = Color(0xFFE8E8E8);
  static const Color _text = Color(0xFF222222);

  bool _busy = false;

  Future<void> _continue(Future<SocialIdentity?> Function() signIn) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final identity = await signIn();
      if (!mounted || identity == null) return;
      final role = context.read<AuthProvider>().continueWithSocial(
            provider: identity.provider,
            subject: identity.subject,
            name: identity.name,
            email: identity.email,
          );
      if (!mounted) return;
      goToRoleHome(context, role);
    } on SocialAuthException catch (error) {
      _show(error.message);
    } catch (_) {
      _show('Sign-in could not finish. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _show(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(tr(message))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textStyle = AppText.style(
      color: _text,
      fontSize: 14,
      fontWeight: FontWeight.w700,
    );
    final style = OutlinedButton.styleFrom(
      foregroundColor: _text,
      minimumSize: const Size(0, 50),
      side: const BorderSide(color: _border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    );

    return Column(
      children: [
        Row(
          children: [
            const Expanded(child: Divider(color: _border)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                tr('or continue with'),
                style: textStyle.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF666666),
                ),
              ),
            ),
            const Expanded(child: Divider(color: _border)),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _busy ? null : () => _continue(SocialSignIn.google),
                icon: const FaIcon(FontAwesomeIcons.google, size: 17),
                label: Text(tr('Google'), style: textStyle),
                style: style,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _busy ? null : () => _continue(SocialSignIn.apple),
                icon: const FaIcon(FontAwesomeIcons.apple, size: 18),
                label: Text(tr('Apple'), style: textStyle),
                style: style,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
