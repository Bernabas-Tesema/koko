import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/utils/phone_launch.dart';

class SupportScreen extends StatelessWidget {
  const SupportScreen({super.key});

  static const Color _textPrimary = Color(0xFF222222);
  static const Color _background = Color(0xFFF8F8F8);

  Future<void> _launch(Uri uri) async {
    if (uri.scheme == 'tel') {
      await openPhoneCall(uri.path);
      return;
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          color: _textPrimary,
        ),
        title: Text(
          'Support',
          style: GoogleFonts.plusJakartaSans(
            color: _textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          _SupportTile(
            icon: Icons.chat_bubble_outline_rounded,
            title: 'Live Chat',
            onTap: () {},
          ),
          _SupportTile(
            icon: Icons.phone_outlined,
            title: 'Call Support',
            onTap: () => _launch(Uri(scheme: 'tel', path: '+251911000111')),
          ),
          _SupportTile(
            icon: Icons.help_outline_rounded,
            title: 'FAQ',
            onTap: () {},
          ),
          _SupportTile(
            icon: Icons.report_gmailerrorred_rounded,
            title: 'Report Issue',
            onTap: () {},
          ),
          _SupportTile(
            icon: Icons.mail_outline_rounded,
            title: 'Email Support',
            onTap: () => _launch(Uri(scheme: 'mailto', path: 'support@koko.et')),
          ),
        ],
      ),
    );
  }
}

class _SupportTile extends StatelessWidget {
  const _SupportTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  static const Color _orange = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFF222222);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: _orange.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: _orange),
        ),
        title: Text(
          title,
          style: GoogleFonts.plusJakartaSans(
            color: _textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
      ),
    );
  }
}
