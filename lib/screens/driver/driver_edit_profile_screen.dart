import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../providers/app_providers.dart';
import '../../providers/driver_provider.dart';

/// Driver updates profile after logging in with admin-issued credentials.
class DriverEditProfileScreen extends StatefulWidget {
  const DriverEditProfileScreen({super.key});

  @override
  State<DriverEditProfileScreen> createState() => _DriverEditProfileScreenState();
}

class _DriverEditProfileScreenState extends State<DriverEditProfileScreen> {
  static const Color _orange = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);
  static const Color _background = Color(0xFFF8F8F8);

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _plateController;
  late final TextEditingController _licenseController;
  String _vehicleType = 'Motorcycle';

  static const _vehicleTypes = ['Motorcycle', 'Bicycle', 'Car', 'Bajaj'];

  @override
  void initState() {
    super.initState();
    final driver = context.read<DriverProvider>();
    final auth = context.read<AuthProvider>();
    _nameController = TextEditingController(
      text: driver.driverName.isNotEmpty ? driver.driverName : auth.fullName,
    );
    _plateController = TextEditingController(text: driver.plateNumber);
    _licenseController = TextEditingController(text: driver.licenseNumber);
    _vehicleType = driver.vehicleType;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _plateController.dispose();
    _licenseController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final name = _nameController.text.trim();
    context.read<AuthProvider>().updateProfileName(name);
    context.read<DriverProvider>().updateProfile(
          name: name,
          vehicleType: _vehicleType,
          plateNumber: _plateController.text.trim(),
          licenseNumber: _licenseController.text.trim(),
        );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF22C55E),
        behavior: SnackBarBehavior.floating,
        content: Text(
          'Profile updated',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
        ),
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final phone = auth.phone.isNotEmpty
        ? auth.phone
        : context.watch<DriverProvider>().driverPhone;

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        elevation: 0,
        title: Text(
          'Edit profile',
          style: GoogleFonts.plusJakartaSans(
            color: _textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            if (auth.isAdminIssuedAccount)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _orange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  'This login was issued by KOKO admin. You can update your name and vehicle details. Phone stays linked to your driver account.',
                  style: GoogleFonts.plusJakartaSans(
                    color: _textSecondary,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ),
            Text('Full name', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _nameController,
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
              decoration: _decoration('Your name'),
            ),
            const SizedBox(height: 14),
            Text('Phone (admin)', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextFormField(
              initialValue: phone,
              enabled: false,
              decoration: _decoration(phone),
            ),
            const SizedBox(height: 14),
            Text('Vehicle type', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _vehicleType,
              items: [
                for (final t in _vehicleTypes)
                  DropdownMenuItem(
                    value: t,
                    child: Text(t, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) => setState(() => _vehicleType = v ?? _vehicleType),
              decoration: _decoration(null),
            ),
            const SizedBox(height: 14),
            Text('Plate number', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _plateController,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9\-]')),
              ],
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
              decoration: _decoration('AM-3-4521'),
            ),
            const SizedBox(height: 14),
            Text('License number', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _licenseController,
              decoration: _decoration('DL-AM-90821'),
            ),
            const SizedBox(height: 28),
            SizedBox(
              height: 54,
              child: ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _orange,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(
                  'Save profile',
                  style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _decoration(String? hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE8E8E8)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE8E8E8)),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE8E8E8)),
      ),
    );
  }
}
