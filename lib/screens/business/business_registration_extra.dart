import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../providers/app_providers.dart';
import '../../providers/business_provider.dart';
import 'business_pending_screen.dart';

class BusinessRegistrationExtra extends StatefulWidget {
  const BusinessRegistrationExtra({super.key});

  @override
  State<BusinessRegistrationExtra> createState() => _BusinessRegistrationExtraState();
}

class _BusinessRegistrationExtraState extends State<BusinessRegistrationExtra> {
  static const Color _orange = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);
  static const Color _background = Color(0xFFF8F8F8);

  final _formKey = GlobalKey<FormState>();
  final _restaurantController = TextEditingController();
  final _addressController = TextEditingController(text: 'Arba Minch');
  final _tinController = TextEditingController();
  String _type = 'Restaurant';

  @override
  void dispose() {
    _restaurantController.dispose();
    _addressController.dispose();
    _tinController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    context.read<BusinessProvider>().registerBusiness(
          phone: auth.phone,
          ownerName: auth.fullName,
          restaurantName: _restaurantController.text.trim(),
          address: _addressController.text.trim(),
          businessType: _type,
          tin: _tinController.text.trim(),
        );
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const BusinessPendingScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        elevation: 0,
        title: Text(
          'Restaurant details',
          style: GoogleFonts.plusJakartaSans(
            color: _textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
            children: [
              Text(
                'Tell us about your restaurant. Admin will review before you go live.',
                style: GoogleFonts.plusJakartaSans(color: _textSecondary, height: 1.4),
              ),
              const SizedBox(height: 20),
              _field('Restaurant name', _restaurantController, 'Secha Kitchen'),
              const SizedBox(height: 14),
              Text('Business type', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _type,
                items: const [
                  DropdownMenuItem(value: 'Restaurant', child: Text('Restaurant')),
                  DropdownMenuItem(value: 'Cafe', child: Text('Cafe')),
                  DropdownMenuItem(value: 'Bakery', child: Text('Bakery')),
                  DropdownMenuItem(value: 'Fast Food', child: Text('Fast Food')),
                ],
                onChanged: (v) => setState(() => _type = v ?? 'Restaurant'),
                decoration: _decoration(),
              ),
              const SizedBox(height: 14),
              _field('Address', _addressController, 'Secha, Arba Minch'),
              const SizedBox(height: 14),
              _field('TIN (optional)', _tinController, '0000000000', requiredField: false),
              const SizedBox(height: 28),
              SizedBox(
                height: 54,
                child: ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _orange,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(
                    'Submit for approval',
                    style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _decoration({String? hint}) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: const Color(0xFFF3F3F3),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
    );
  }

  Widget _field(
    String label,
    TextEditingController controller,
    String hint, {
    bool requiredField = true,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          validator: requiredField
              ? (v) => (v == null || v.trim().isEmpty) ? 'Required' : null
              : null,
          decoration: _decoration(hint: hint),
        ),
      ],
    );
  }
}
