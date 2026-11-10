import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/utils/file_pick_helper.dart';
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

  PickedAppFile? _businessLicense;
  PickedAppFile? _tradeLicense;
  PickedAppFile? _ownerId;
  PickedAppFile? _healthCert;
  String? _docsError;
  bool _picking = false;

  @override
  void dispose() {
    _restaurantController.dispose();
    _addressController.dispose();
    _tinController.dispose();
    super.dispose();
  }

  Future<void> _attachDoc(String kind) async {
    if (_picking) return;
    setState(() {
      _picking = true;
      _docsError = null;
    });

    try {
      final imagesOnly = kind == 'Owner ID';
      final file = await showModalBottomSheet<PickedAppFile?>(
        context: context,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (ctx) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Upload $kind',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                      color: _textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Opens your device file manager or gallery.',
                    style: GoogleFonts.plusJakartaSans(color: _textSecondary, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  ListTile(
                    leading: const Icon(Icons.photo_library_outlined, color: _orange),
                    title: Text(
                      'Gallery / photos',
                      style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
                    ),
                    onTap: () async {
                      final pickedFile = await FilePickHelper.pickImage();
                      if (ctx.mounted) Navigator.pop(ctx, pickedFile);
                    },
                  ),
                  if (!imagesOnly)
                    ListTile(
                      leading: const Icon(Icons.folder_open_rounded, color: _orange),
                      title: Text(
                        'Files (PDF / image)',
                        style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
                      ),
                      onTap: () async {
                        final pickedFile = await FilePickHelper.pickDocument();
                        if (ctx.mounted) Navigator.pop(ctx, pickedFile);
                      },
                    ),
                ],
              ),
            ),
          );
        },
      );

      if (file == null) return;
      setState(() {
        switch (kind) {
          case 'Business license':
            _businessLicense = file;
          case 'Trade license':
            _tradeLicense = file;
          case 'Owner ID':
            _ownerId = file;
          case 'Health certificate':
            _healthCert = file;
        }
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not open file manager: $e',
            style: GoogleFonts.plusJakartaSans(),
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _submit() {
    final formOk = _formKey.currentState!.validate();
    final docsOk =
        _businessLicense != null && _tradeLicense != null && _ownerId != null;

    if (!docsOk) {
      setState(() {
        _docsError = 'Upload business license, trade license, and owner ID from your files';
      });
    }
    if (!formOk || !docsOk) return;

    final auth = context.read<AuthProvider>();
    context.read<BusinessProvider>().registerBusiness(
          phone: auth.phone,
          ownerName: auth.fullName,
          restaurantName: _restaurantController.text.trim(),
          address: _addressController.text.trim(),
          businessType: _type,
          tin: _tinController.text.trim(),
          businessLicenseDoc: _businessLicense!.name,
          tradeLicenseDoc: _tradeLicense!.name,
          ownerIdDoc: _ownerId!.name,
          healthCertificateDoc: _healthCert?.name ?? '',
          businessLicensePath: _businessLicense!.path,
          tradeLicensePath: _tradeLicense!.path,
          ownerIdPath: _ownerId!.path,
          healthCertificatePath: _healthCert?.path,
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
          'Restaurant registration',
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
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
            children: [
              SizedBox(
                height: 142,
                width: double.infinity,
                child: Row(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 16),
                        child: Text(
                          'Build your restaurant\nwith KOKO',
                          style: GoogleFonts.plusJakartaSans(
                            color: _orange,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            height: 1.15,
                          ),
                        ),
                      ),
                    ),
                    Image.asset(
                      'assets/images/rider.jpg',
                      width: 160,
                      height: 142,
                      fit: BoxFit.contain,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Upload real license files from your device. Admin reviews them before approval.',
                style: GoogleFonts.plusJakartaSans(color: _textSecondary, height: 1.4),
              ),
              const SizedBox(height: 20),
              _field('Restaurant name', _restaurantController, 'Secha Kitchen'),
              const SizedBox(height: 14),
              Text('Business type', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                isExpanded: true,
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
              Text('TIN number *', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _tinController,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(10),
                ],
                validator: (v) {
                  final value = v?.trim() ?? '';
                  if (value.isEmpty) return 'TIN number is required';
                  if (value.length < 10) return 'Enter a valid 10-digit TIN';
                  return null;
                },
                decoration: _decoration(hint: '0000000000'),
              ),
              const SizedBox(height: 22),
              Text(
                'Required documents *',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: _textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Tap each item to open your phone file manager or gallery.',
                style: GoogleFonts.plusJakartaSans(color: _textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 12),
              _DocUploadTile(
                title: 'Business license',
                subtitle: 'PDF or photo from files',
                fileName: _businessLicense?.name,
                requiredDoc: true,
                onTap: _picking ? null : () => _attachDoc('Business license'),
                onClear: () => setState(() => _businessLicense = null),
              ),
              const SizedBox(height: 10),
              _DocUploadTile(
                title: 'Trade license',
                subtitle: 'PDF or photo from files',
                fileName: _tradeLicense?.name,
                requiredDoc: true,
                onTap: _picking ? null : () => _attachDoc('Trade license'),
                onClear: () => setState(() => _tradeLicense = null),
              ),
              const SizedBox(height: 10),
              _DocUploadTile(
                title: 'Owner ID',
                subtitle: 'Photo from gallery / files',
                fileName: _ownerId?.name,
                requiredDoc: true,
                onTap: _picking ? null : () => _attachDoc('Owner ID'),
                onClear: () => setState(() => _ownerId = null),
              ),
              const SizedBox(height: 10),
              _DocUploadTile(
                title: 'Health certificate',
                subtitle: 'Optional',
                fileName: _healthCert?.name,
                requiredDoc: false,
                onTap: _picking ? null : () => _attachDoc('Health certificate'),
                onClear: () => setState(() => _healthCert = null),
              ),
              if (_docsError != null) ...[
                const SizedBox(height: 10),
                Text(
                  _docsError!,
                  style: GoogleFonts.plusJakartaSans(
                    color: const Color(0xFFEF4444),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 28),
              SizedBox(
                height: 54,
                child: ElevatedButton(
                  onPressed: _picking ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _orange,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: Text(
                    _picking ? 'Opening files…' : 'Submit for approval',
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

  Widget _field(String label, TextEditingController controller, String hint) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
          decoration: _decoration(hint: hint),
        ),
      ],
    );
  }
}

class _DocUploadTile extends StatelessWidget {
  const _DocUploadTile({
    required this.title,
    required this.subtitle,
    required this.fileName,
    required this.requiredDoc,
    required this.onTap,
    required this.onClear,
  });

  final String title;
  final String subtitle;
  final String? fileName;
  final bool requiredDoc;
  final VoidCallback? onTap;
  final VoidCallback onClear;

  static const Color _orange = Color(0xFFF59E0B);

  @override
  Widget build(BuildContext context) {
    final uploaded = fileName != null;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: uploaded ? const Color(0xFF22C55E) : const Color(0xFFE8E8E8),
              width: uploaded ? 1.4 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: uploaded
                      ? const Color(0xFF22C55E).withValues(alpha: 0.12)
                      : _orange.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  uploaded ? Icons.check_circle_rounded : Icons.folder_open_rounded,
                  color: uploaded ? const Color(0xFF16A34A) : _orange,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            style: GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF222222),
                            ),
                          ),
                        ),
                        if (requiredDoc) ...[
                          const SizedBox(width: 6),
                          Text(
                            'Required',
                            style: GoogleFonts.plusJakartaSans(
                              color: const Color(0xFFEF4444),
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      uploaded ? fileName! : subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        color: const Color(0xFF666666),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (uploaded)
                IconButton(
                  onPressed: onClear,
                  icon: const Icon(Icons.close_rounded, size: 20),
                  color: const Color(0xFF9E9E9E),
                )
              else
                const Icon(Icons.chevron_right_rounded, color: Color(0xFF9E9E9E)),
            ],
          ),
        ),
      ),
    );
  }
}
