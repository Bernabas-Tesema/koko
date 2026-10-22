import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../providers/business_provider.dart';

class BusinessRestaurantScreen extends StatefulWidget {
  const BusinessRestaurantScreen({super.key, this.scrollToHours = false});

  final bool scrollToHours;

  @override
  State<BusinessRestaurantScreen> createState() => _BusinessRestaurantScreenState();
}

class _BusinessRestaurantScreenState extends State<BusinessRestaurantScreen> {
  static const Color _orange = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);
  static const Color _background = Color(0xFFF8F8F8);

  late final TextEditingController _nameCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _cuisineCtrl;
  late final TextEditingController _latCtrl;
  late final TextEditingController _lngCtrl;
  double _radius = 4.5;
  double _minOrder = 100;
  final _hoursKey = GlobalKey();
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final biz = context.read<BusinessProvider>();
    _nameCtrl = TextEditingController(text: biz.restaurantName);
    _descCtrl = TextEditingController(text: biz.description);
    _phoneCtrl = TextEditingController(text: biz.phone);
    _addressCtrl = TextEditingController(text: biz.address);
    _cuisineCtrl = TextEditingController(text: biz.cuisineInfo);
    _latCtrl = TextEditingController(text: biz.latitude.toStringAsFixed(4));
    _lngCtrl = TextEditingController(text: biz.longitude.toStringAsFixed(4));
    _radius = biz.deliveryRadiusKm;
    _minOrder = biz.minOrder;

    if (widget.scrollToHours) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _hoursKey.currentContext;
        if (ctx != null) {
          Scrollable.ensureVisible(
            ctx,
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOutCubic,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    if (_initialized) {
      _nameCtrl.dispose();
      _descCtrl.dispose();
      _phoneCtrl.dispose();
      _addressCtrl.dispose();
      _cuisineCtrl.dispose();
      _latCtrl.dispose();
      _lngCtrl.dispose();
    }
    super.dispose();
  }

  void _save() {
    context.read<BusinessProvider>().updateRestaurant(
          name: _nameCtrl.text.trim(),
          description: _descCtrl.text.trim(),
          phone: _phoneCtrl.text.trim(),
          address: _addressCtrl.text.trim(),
          cuisineInfo: _cuisineCtrl.text.trim(),
          latitude: double.tryParse(_latCtrl.text.trim()),
          longitude: double.tryParse(_lngCtrl.text.trim()),
          deliveryRadiusKm: _radius,
          minOrder: _minOrder,
        );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Restaurant details saved. Sensitive changes may need admin approval.',
          style: GoogleFonts.plusJakartaSans(),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _mockUpload(String label) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$label upload coming soon',
          style: GoogleFonts.plusJakartaSans(),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _editHour(int index) async {
    final biz = context.read<BusinessProvider>();
    final hour = biz.workingHours[index];
    final openCtrl = TextEditingController(text: hour.openTime);
    final closeCtrl = TextEditingController(text: hour.closeTime);
    var closed = hour.isClosed;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setLocal) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              title: Text(
                hour.day,
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      'Closed',
                      style: GoogleFonts.plusJakartaSans(),
                    ),
                    value: closed,
                    activeThumbColor: Colors.white,
                    activeTrackColor: _orange,
                    onChanged: (v) => setLocal(() => closed = v),
                  ),
                  if (!closed) ...[
                    TextField(
                      controller: openCtrl,
                      style: GoogleFonts.plusJakartaSans(),
                      decoration: InputDecoration(
                        labelText: 'Open (HH:mm)',
                        labelStyle: GoogleFonts.plusJakartaSans(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: closeCtrl,
                      style: GoogleFonts.plusJakartaSans(),
                      decoration: InputDecoration(
                        labelText: 'Close (HH:mm)',
                        labelStyle: GoogleFonts.plusJakartaSans(),
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text('Cancel', style: GoogleFonts.plusJakartaSans()),
                ),
                ElevatedButton(
                  onPressed: () {
                    biz.updateWorkingHour(
                      index,
                      openTime: openCtrl.text.trim(),
                      closeTime: closeCtrl.text.trim(),
                      isClosed: closed,
                    );
                    Navigator.pop(ctx);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _orange,
                    foregroundColor: Colors.white,
                  ),
                  child: Text(
                    'Save',
                    style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    openCtrl.dispose();
    closeCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final biz = context.watch<BusinessProvider>();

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
          'Restaurant',
          style: GoogleFonts.plusJakartaSans(
            color: _textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
        actions: [
          TextButton(
            onPressed: _save,
            child: Text(
              'Save',
              style: GoogleFonts.plusJakartaSans(
                color: _orange,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          _SectionCard(
            child: Column(
              children: [
                _Field(label: 'Name', controller: _nameCtrl),
                const SizedBox(height: 12),
                _Field(label: 'Description', controller: _descCtrl, maxLines: 3),
                const SizedBox(height: 12),
                _Field(label: 'Cuisine / categories', controller: _cuisineCtrl),
                const SizedBox(height: 12),
                _Field(label: 'Phone', controller: _phoneCtrl),
                const SizedBox(height: 12),
                _Field(label: 'Address', controller: _addressCtrl, maxLines: 2),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _Field(label: 'Latitude', controller: _latCtrl)),
                    const SizedBox(width: 10),
                    Expanded(child: _Field(label: 'Longitude', controller: _lngCtrl)),
                  ],
                ),
                const SizedBox(height: 18),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Logo & cover: tap below to update photos',
                    style: GoogleFonts.plusJakartaSans(
                      color: _textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _mockUpload('Logo'),
                        icon: const Icon(Icons.image_outlined),
                        label: const Text('Logo'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _mockUpload('Cover'),
                        icon: const Icon(Icons.photo_outlined),
                        label: const Text('Cover'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Delivery radius · ${_radius.toStringAsFixed(1)} km',
                    style: GoogleFonts.plusJakartaSans(
                      color: _textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
                Slider(
                  value: _radius,
                  min: 1,
                  max: 15,
                  divisions: 28,
                  activeColor: _orange,
                  label: '${_radius.toStringAsFixed(1)} km',
                  onChanged: (v) => setState(() => _radius = v),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Minimum order · ETB ${_minOrder.toStringAsFixed(0)}',
                    style: GoogleFonts.plusJakartaSans(
                      color: _textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
                Slider(
                  value: _minOrder,
                  min: 50,
                  max: 500,
                  divisions: 45,
                  activeColor: _orange,
                  label: 'ETB ${_minOrder.toStringAsFixed(0)}',
                  onChanged: (v) => setState(() => _minOrder = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _UploadButton(
                  icon: Icons.image_outlined,
                  label: 'Upload Logo',
                  onTap: () => _mockUpload('Logo'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _UploadButton(
                  icon: Icons.photo_outlined,
                  label: 'Upload Cover',
                  onTap: () => _mockUpload('Cover'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            key: _hoursKey,
            'Working hours',
            style: GoogleFonts.plusJakartaSans(
              color: _textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Tap a day to edit open / close times',
            style: GoogleFonts.plusJakartaSans(
              color: _textSecondary,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 12),
          _SectionCard(
            child: Column(
              children: List.generate(biz.workingHours.length, (index) {
                final hour = biz.workingHours[index];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  onTap: () => _editHour(index),
                  title: Text(
                    hour.day,
                    style: GoogleFonts.plusJakartaSans(
                      color: _textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    hour.isClosed
                        ? 'Closed'
                        : '${hour.openTime} – ${hour.closeTime}',
                    style: GoogleFonts.plusJakartaSans(
                      color: hour.isClosed
                          ? const Color(0xFFEF4444)
                          : _textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  trailing: const Icon(Icons.edit_outlined, size: 18),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.controller,
    this.maxLines = 1,
  });

  final String label;
  final TextEditingController controller;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: GoogleFonts.plusJakartaSans(color: const Color(0xFF222222)),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.plusJakartaSans(color: const Color(0xFF666666)),
        filled: true,
        fillColor: const Color(0xFFF3F3F3),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

class _UploadButton extends StatelessWidget {
  const _UploadButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  static const Color _orange = Color(0xFFF59E0B);

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, color: _orange),
      label: Text(
        label,
        style: GoogleFonts.plusJakartaSans(
          color: const Color(0xFF222222),
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      ),
      style: OutlinedButton.styleFrom(
        side: const BorderSide(color: Color(0xFFE8E8E8)),
        backgroundColor: Colors.white,
        minimumSize: const Size(0, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
