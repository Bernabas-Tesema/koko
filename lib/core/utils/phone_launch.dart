import 'package:url_launcher/url_launcher.dart';

/// Opens the phone's call app with [phone] ready to dial.
Future<bool> openPhoneCall(String phone) async {
  final cleaned = phone.replaceAll(RegExp(r'[^\d+]'), '');
  if (cleaned.isEmpty) return false;
  final uri = Uri(scheme: 'tel', path: cleaned);
  return launchUrl(uri, mode: LaunchMode.externalApplication);
}

/// Opens the phone's messages app for [phone].
Future<bool> openPhoneSms(String phone) async {
  final cleaned = phone.replaceAll(RegExp(r'[^\d+]'), '');
  if (cleaned.isEmpty) return false;
  final uri = Uri(scheme: 'sms', path: cleaned);
  return launchUrl(uri, mode: LaunchMode.externalApplication);
}
