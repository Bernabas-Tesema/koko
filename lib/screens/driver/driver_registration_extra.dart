import 'package:flutter/material.dart';
import 'package:koko_delivery/core/i18n/l10n.dart';
import 'package:koko_delivery/core/theme/app_text.dart';
import 'package:provider/provider.dart';

import '../../providers/driver_provider.dart';

/// Optional onboarding form for vehicle type, plate, and license.
/// Can be shown from signup later for driver role.
class DriverRegistrationExtra extends StatefulWidget {
  const DriverRegistrationExtra({super.key});

  @override
  State<DriverRegistrationExtra> createState() => _DriverRegistrationExtraState();
}

class _DriverRegistrationExtraState extends State<DriverRegistrationExtra> {
  static const Color _brand = Color(0xFF06C167);
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);
  static const Color _background = Color(0xFFF6F6F6);

  final _formKey = GlobalKey<FormState>();
  final _plateController = TextEditingController();
  final _licenseController = TextEditingController();
  String _vehicleType = 'Motorcycle';

  static const _vehicleTypes = [
    'Motorcycle',
    'Bicycle',
    'Car',
    'Bajaj',
  ];

  @override
  void initState() {
    super.initState();
    final driver = context.read<DriverProvider>();
    _vehicleType = driver.vehicleType;
    _plateController.text = driver.plateNumber;
    _licenseController.text = 'DL-AM-90821';
  }

  @override
  void dispose() {
    _plateController.dispose();
    _licenseController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    context.read<DriverProvider>().updateVehicleInfo(
          vehicleType: _vehicleType,
          plateNumber: _plateController.text.trim(),
        );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF22C55E),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Text(
          tr('Vehicle details saved'),
          style: AppText.style(fontWeight: FontWeight.w600),
        ),
      ),
    );
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          color: _textPrimary,
        ),
        title: Text(
          tr('Driver details'),
          style: AppText.style(
            color: _textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Text(
              tr('Tell us about your vehicle so we can match you with deliveries.'),
              style: AppText.style(
                color: _textSecondary,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: _vehicleType,
                    decoration: InputDecoration(
                      labelText: tr('Vehicle type'),
                      filled: true,
                      fillColor: const Color(0xFFF3F3F3),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    items: _vehicleTypes
                        .map(
                          (v) => DropdownMenuItem(
                            value: v,
                            child: Text(v, maxLines: 1, overflow: TextOverflow.ellipsis),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _vehicleType = v);
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _plateController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                      labelText: tr('Plate number'),
                      hintText: tr('AM-3-4521'),
                      filled: true,
                      fillColor: const Color(0xFFF3F3F3),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Enter plate number';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _licenseController,
                    decoration: InputDecoration(
                      labelText: tr('License number'),
                      hintText: tr('DL-XXXXXX'),
                      filled: true,
                      fillColor: const Color(0xFFF3F3F3),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Enter license number';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: _brand,
                foregroundColor: Colors.white,
                elevation: 0,
                minimumSize: const Size(double.infinity, 56),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                tr('Save details'),
                style: AppText.style(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
