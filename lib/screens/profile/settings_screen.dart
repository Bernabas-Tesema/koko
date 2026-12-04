import 'package:flutter/material.dart';
import 'package:koko_delivery/core/i18n/l10n.dart';
import 'package:koko_delivery/core/theme/app_text.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _background = Color(0xFFF6F6F6);

  String get _language => L10n.instance.isAmharic ? tr('Amharic') : tr('English');
  bool _notifications = true;
  bool _darkMode = false;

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
          tr('Settings'),
          style: AppText.style(
            color: _textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          _Section(
            children: [
              _OptionTile(
                title: tr('Language'),
                subtitle: _language == 'Amharic' ? 'አማርኛ' : 'English',
                trailing: DropdownButton<String>(
                  value: _language,
                  underline: const SizedBox.shrink(),
                  items: [
                    DropdownMenuItem(value: 'English', child: Text('English')),
                    DropdownMenuItem(value: 'Amharic', child: Text('አማርኛ')),
                  ],
                  onChanged: (value) => L10n.instance.setLanguage(value == 'Amharic' ? 'am' : 'en', context: context),
                ),
              ),
              _SwitchTile(
                title: tr('Notifications'),
                value: _notifications,
                onChanged: (v) => setState(() => _notifications = v),
              ),
              _SwitchTile(
                title: tr('Dark Mode'),
                value: _darkMode,
                onChanged: (v) => setState(() => _darkMode = v),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _Section(
            children: [
              _OptionTile(title: tr('Privacy')),
              _OptionTile(title: tr('Terms')),
              _OptionTile(title: tr('About')),
              _OptionTile(title: tr('App Version'), subtitle: '1.0.0'),
            ],
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(children: children),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({this.title = '', this.subtitle, this.trailing});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(tr(title),
        style: AppText.style(
          color: const Color(0xFF222222),
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle!,
              style: AppText.style(
                color: const Color(0xFF666666),
                fontSize: 12,
              ),
            ),
      trailing: trailing ?? const Icon(Icons.chevron_right_rounded),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      title: Text(tr(title),
        style: AppText.style(
          color: const Color(0xFF222222),
          fontWeight: FontWeight.w600,
        ),
      ),
      value: value,
      activeThumbColor: const Color(0xFF06C167),
      onChanged: onChanged,
    );
  }
}
