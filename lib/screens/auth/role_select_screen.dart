import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/user_role.dart';
import 'login_screen.dart';
import 'signup_screen.dart';

/// Create-account entry matching the KOKO marketing layout.
class RoleSelectScreen extends StatelessWidget {
  const RoleSelectScreen({super.key, this.forSignup = true});

  /// Kept for call-site compatibility; this screen is always create-account.
  final bool forSignup;

  static const Color _orange = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);
  static const Color _background = Color(0xFFF8F8F8);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
          child: Column(
            children: [
              Text(
                'KOKO Delivery',
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  color: _orange,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const Spacer(flex: 2),
              Text(
                'Create an Account',
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  color: _textPrimary,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Choose how you want to use KOKO Delivery.',
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  color: _textSecondary,
                  fontSize: 14,
                  height: 1.4,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 28),
              _AccountOptionCard(
                emoji: '🍔',
                title: 'Order Food',
                lines: const [
                  'Register as a Customer',
                  'Browse restaurants and place orders',
                ],
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SignupScreen(role: UserRole.customer),
                    ),
                  );
                },
              ),
              const SizedBox(height: 14),
              _AccountOptionCard(
                emoji: '🏪',
                title: 'Register Restaurant',
                lines: const [
                  'Sell your food on KOKO Delivery',
                ],
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          const SignupScreen(role: UserRole.businessOwner),
                    ),
                  );
                },
              ),
              const Spacer(flex: 3),
              Text(
                'Already have an account?',
                style: GoogleFonts.plusJakartaSans(
                  color: _textSecondary,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const LoginRoleScreen(),
                    ),
                  );
                },
                child: Text(
                  'Login',
                  style: GoogleFonts.plusJakartaSans(
                    color: _orange,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
/// Login role picker (includes Driver).
class LoginRoleScreen extends StatelessWidget {
  const LoginRoleScreen({super.key});

  static const Color _orange = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F8),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8F8F8),
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          color: _textPrimary,
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Login',
                style: GoogleFonts.plusJakartaSans(
                  color: _textPrimary,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Choose your account type to continue.',
                style: GoogleFonts.plusJakartaSans(
                  color: _textSecondary,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 24),
              _AccountOptionCard(
                emoji: '🍔',
                title: 'Customer',
                lines: const ['Order food from local restaurants'],
                onTap: () => _login(context, UserRole.customer),
              ),
              const SizedBox(height: 14),
              _AccountOptionCard(
                emoji: '🏪',
                title: 'Restaurant',
                lines: const ['Manage your restaurant and orders'],
                onTap: () => _login(context, UserRole.businessOwner),
              ),
              const SizedBox(height: 14),
              _AccountOptionCard(
                emoji: '🛵',
                title: 'Driver',
                lines: const ['Deliver orders and earn with KOKO'],
                onTap: () => _login(context, UserRole.driver),
              ),
              const Spacer(),
              Center(
                child: TextButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const SignupScreen(role: UserRole.driver),
                      ),
                    );
                  },
                  child: Text(
                    'New driver? Register here',
                    style: GoogleFonts.plusJakartaSans(
                      color: _orange,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _login(BuildContext context, UserRole role) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => LoginScreen(role: role)),
    );
  }
}

class _AccountOptionCard extends StatelessWidget {
  const _AccountOptionCard({
    required this.emoji,
    required this.title,
    required this.lines,
    required this.onTap,
  });

  final String emoji;
  final String title;
  final List<String> lines;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 18, 16, 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE8E8E8), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 28)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.plusJakartaSans(
                        color: const Color(0xFF222222),
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    for (final line in lines) ...[
                      Text(
                        line,
                        style: GoogleFonts.plusJakartaSans(
                          color: const Color(0xFF666666),
                          fontSize: 13,
                          height: 1.35,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (line != lines.last) const SizedBox(height: 2),
                    ],
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF9E9E9E),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
