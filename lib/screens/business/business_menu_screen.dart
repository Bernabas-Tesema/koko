import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/navigation/app_transitions.dart';
import '../../core/utils/file_pick_helper.dart';
import '../../providers/business_provider.dart';
import '../../widgets/state_widgets.dart';

class BusinessMenuScreen extends StatefulWidget {
  const BusinessMenuScreen({super.key});

  @override
  State<BusinessMenuScreen> createState() => _BusinessMenuScreenState();
}

class _BusinessMenuScreenState extends State<BusinessMenuScreen> {
  static const Color _orange = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);
  static const Color _background = Color(0xFFF8F8F8);

  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final biz = context.watch<BusinessProvider>();
    final items = biz.menu.where((m) {
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return m.name.toLowerCase().contains(q) ||
          m.category.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        elevation: 0,
        title: Text(
          'Menu',
          style: GoogleFonts.plusJakartaSans(
            color: _textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 72),
        child: FloatingActionButton.extended(
          onPressed: () async {
            await context.pushFadeSlide(const BusinessAddMenuItemScreen());
          },
          backgroundColor: _orange,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add_rounded),
          label: Text(
            'Add menu item',
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
          ),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _query = v.trim()),
              style: GoogleFonts.plusJakartaSans(color: _textPrimary),
              decoration: InputDecoration(
                hintText: 'Search menu items…',
                hintStyle: GoogleFonts.plusJakartaSans(color: _textSecondary),
                prefixIcon: const Icon(Icons.search_rounded, color: _textSecondary),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? AppEmptyState(
                    icon: Icons.restaurant_menu_outlined,
                    title: 'No menu items yet',
                    message: _query.isEmpty
                        ? 'Tap Add menu item to create your first dish.'
                        : 'Try a different search term.',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
                    itemCount: items.length,
                    itemBuilder: (_, index) => _MenuFoodCard(item: items[index]),
                  ),
          ),
        ],
      ),
    );
  }
}

class BusinessAddMenuItemScreen extends StatefulWidget {
  const BusinessAddMenuItemScreen({super.key});

  @override
  State<BusinessAddMenuItemScreen> createState() => _BusinessAddMenuItemScreenState();
}

class _BusinessAddMenuItemScreenState extends State<BusinessAddMenuItemScreen> {
  static const Color _orange = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);

  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _prepCtrl = TextEditingController(text: '15');
  String _category = BusinessProvider.menuCategories.first;
  PickedAppFile? _image;
  bool _picking = false;
  final _extraNameCtrl = TextEditingController();
  final _extraPriceCtrl = TextEditingController();
  final List<MenuExtra> _extras = [];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    _descCtrl.dispose();
    _prepCtrl.dispose();
    _extraNameCtrl.dispose();
    _extraPriceCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final file = await FilePickHelper.pickImage();
      if (file != null) setState(() => _image = file);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not open gallery: $e', style: GoogleFonts.plusJakartaSans()),
          backgroundColor: const Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    context.read<BusinessProvider>().addFood(
          name: _nameCtrl.text.trim(),
          price: double.parse(_priceCtrl.text.trim()),
          category: _category,
          description: _descCtrl.text.trim().isEmpty
              ? 'Freshly added by restaurant'
              : _descCtrl.text.trim(),
          prepMinutes: int.tryParse(_prepCtrl.text.trim()) ?? 15,
          localImagePath: _image?.path,
          localImageBytes: _image?.bytes,
          extras: List<MenuExtra>.from(_extras),
        );
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Menu item added', style: GoogleFonts.plusJakartaSans()),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF22C55E),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F8),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8F8F8),
        elevation: 0,
        title: Text(
          'Add menu item',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: _textPrimary),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            GestureDetector(
              onTap: _picking ? null : _pickImage,
              child: Container(
                height: 180,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE8E8E8)),
                ),
                clipBehavior: Clip.antiAlias,
                child: _image == null
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_photo_alternate_outlined, size: 40, color: _orange),
                          const SizedBox(height: 8),
                          Text(
                            _picking ? 'Opening gallery…' : 'Add food photo from gallery',
                            style: GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.w700,
                              color: _textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Opens your device file manager / photos',
                            style: GoogleFonts.plusJakartaSans(color: _textSecondary, fontSize: 12),
                          ),
                        ],
                      )
                    : Stack(
                        fit: StackFit.expand,
                        children: [
                          _PreviewImage(file: _image!),
                          Positioned(
                            right: 10,
                            top: 10,
                            child: Material(
                              color: Colors.black54,
                              shape: const CircleBorder(),
                              child: IconButton(
                                onPressed: () => setState(() => _image = null),
                                icon: const Icon(Icons.close, color: Colors.white, size: 18),
                              ),
                            ),
                          ),
                          Positioned(
                            left: 12,
                            bottom: 12,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.black54,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                _image!.name,
                                style: GoogleFonts.plusJakartaSans(color: Colors.white, fontSize: 11),
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 18),
            Text('Food name *', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _nameCtrl,
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
              decoration: _dec('KOKO Special Burger'),
            ),
            const SizedBox(height: 14),
            Text('Price (ETB) *', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _priceCtrl,
              keyboardType: TextInputType.number,
              validator: (v) {
                final n = double.tryParse(v ?? '');
                if (n == null || n <= 0) return 'Enter a valid price';
                return null;
              },
              decoration: _dec('280'),
            ),
            const SizedBox(height: 14),
            Text('Category *', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _category,
              items: [
                for (final c in BusinessProvider.menuCategories)
                  DropdownMenuItem(
                    value: c,
                    child: Text(c, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) => setState(() => _category = v ?? _category),
              decoration: _dec(null),
            ),
            const SizedBox(height: 14),
            Text('Description', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _descCtrl,
              maxLines: 3,
              decoration: _dec('Ingredients, taste, portion…'),
            ),
            const SizedBox(height: 14),
            Text('Prep time (minutes)', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _prepCtrl,
              keyboardType: TextInputType.number,
              decoration: _dec('15'),
            ),
            const SizedBox(height: 14),
            Text('Optional extras', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _extraNameCtrl,
                    decoration: _dec('Extra cheese'),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 90,
                  child: TextField(
                    controller: _extraPriceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: _dec('ETB'),
                  ),
                ),
                IconButton(
                  onPressed: () {
                    final name = _extraNameCtrl.text.trim();
                    final price = double.tryParse(_extraPriceCtrl.text.trim()) ?? 0;
                    if (name.isEmpty || price <= 0) return;
                    setState(() {
                      _extras.add(MenuExtra(
                        id: 'x_${DateTime.now().millisecondsSinceEpoch}',
                        name: name,
                        price: price,
                      ));
                      _extraNameCtrl.clear();
                      _extraPriceCtrl.clear();
                    });
                  },
                  icon: const Icon(Icons.add_circle, color: Color(0xFFF59E0B)),
                ),
              ],
            ),
            for (final e in _extras)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(e.name, style: GoogleFonts.plusJakartaSans()),
                trailing: Text('ETB ${e.price.toStringAsFixed(0)}'),
              ),
            const SizedBox(height: 28),            SizedBox(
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
                  'Save to menu',
                  style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _dec(String? hint) {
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
    );
  }
}

class _PreviewImage extends StatelessWidget {
  const _PreviewImage({required this.file});
  final PickedAppFile file;

  @override
  Widget build(BuildContext context) {
    if (file.hasPreviewBytes) {
      return Image.memory(Uint8List.fromList(file.bytes!), fit: BoxFit.cover);
    }
    if (!kIsWeb && file.hasLocalPath) {
      return Image.file(File(file.path!), fit: BoxFit.cover);
    }
    return const ColoredBox(
      color: Color(0xFFF3F3F3),
      child: Icon(Icons.insert_drive_file_outlined, size: 40),
    );
  }
}

class _MenuIconButton extends StatelessWidget {
  const _MenuIconButton({
    required this.tooltip,
    required this.onPressed,
    required this.icon,
    required this.color,
  });

  final String tooltip;
  final VoidCallback onPressed;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 32, height: 32),
      icon: Icon(icon, color: color, size: 20),
    );
  }
}

class _MenuFoodCard extends StatelessWidget {
  const _MenuFoodCard({required this.item});

  final BusinessMenuItem item;

  static const Color _orange = Color(0xFFF59E0B);
  static const Color _textPrimary = Color(0xFF222222);
  static const Color _textSecondary = Color(0xFF666666);

  Widget _thumb() {
    if (item.localImageBytes != null && item.localImageBytes!.isNotEmpty) {
      return Image.memory(Uint8List.fromList(item.localImageBytes!), fit: BoxFit.cover);
    }
    if (!kIsWeb && item.localImagePath != null && item.localImagePath!.isNotEmpty) {
      return Image.file(File(item.localImagePath!), fit: BoxFit.cover);
    }
    return Image.network(
      item.imageUrl,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(
        color: const Color(0xFFF3F3F3),
        child: const Icon(Icons.restaurant_rounded, color: _orange),
      ),
    );
  }

  void _preview(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Text(
                'Customer preview',
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 16),
              ),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(height: 160, width: double.infinity, child: _thumb()),
            ),
            const SizedBox(height: 12),
            Text(item.name, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 18)),
            Text(
              'ETB ${item.price.toStringAsFixed(0)} · ${item.prepMinutes} min',
              style: GoogleFonts.plusJakartaSans(color: _orange, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(item.description, style: GoogleFonts.plusJakartaSans(color: _textSecondary)),
            if (item.extras.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text('Extras', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700)),
              for (final e in item.extras)
                Text('· ${e.name} (+ETB ${e.price.toStringAsFixed(0)})'),
            ],
            if (item.isOutOfStock)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Temporarily out of stock',
                  style: GoogleFonts.plusJakartaSans(color: const Color(0xFFEF4444), fontWeight: FontWeight.w700),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _edit(BuildContext context, BusinessProvider biz) async {
    final nameCtrl = TextEditingController(text: item.name);
    final priceCtrl = TextEditingController(text: item.price.toStringAsFixed(0));
    final descCtrl = TextEditingController(text: item.description);
    final prepCtrl = TextEditingController(text: '${item.prepMinutes}');
    var category = item.category;
    if (!BusinessProvider.menuCategories.contains(category)) {
      category = BusinessProvider.menuCategories.first;
    }
    var outOfStock = item.isOutOfStock;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text('Edit food', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Name')),
                TextField(
                  controller: priceCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Price (ETB)'),
                ),
                TextField(controller: descCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Description')),
                TextField(
                  controller: prepCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Prep minutes'),
                ),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: category,
                  items: [
                    for (final c in BusinessProvider.menuCategories)
                      DropdownMenuItem(
                        value: c,
                        child: Text(c, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (v) => setLocal(() => category = v ?? category),
                  decoration: const InputDecoration(labelText: 'Category'),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Out of stock'),
                  value: outOfStock,
                  onChanged: (v) => setLocal(() => outOfStock = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                biz.updateFood(
                  item.id,
                  name: nameCtrl.text.trim(),
                  price: double.tryParse(priceCtrl.text.trim()),
                  description: descCtrl.text.trim(),
                  prepMinutes: int.tryParse(prepCtrl.text.trim()),
                  category: category,
                  isOutOfStock: outOfStock,
                  stock: outOfStock ? 0 : (item.stock == 0 ? 20 : item.stock),
                );
                Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final biz = context.read<BusinessProvider>();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(color: Color(0x14000000), blurRadius: 16, offset: Offset(0, 6)),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(width: 78, height: 78, child: _thumb()),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: GoogleFonts.plusJakartaSans(
                    color: _textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${item.category} · ETB ${item.price.toStringAsFixed(0)} · ${item.prepMinutes} min',
                  style: GoogleFonts.plusJakartaSans(color: _textSecondary, fontSize: 12),
                ),
                if (item.isOutOfStock)
                  Text(
                    'Out of stock',
                    style: GoogleFonts.plusJakartaSans(
                      color: const Color(0xFFEF4444),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Switch.adaptive(
                      value: item.isAvailable,
                      activeTrackColor: const Color(0xFF22C55E),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      onChanged: (_) => biz.toggleFoodAvailability(item.id),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        item.isAvailable ? 'Available' : 'Hidden',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                    ),
                    _MenuIconButton(
                      tooltip: 'Preview',
                      onPressed: () => _preview(context),
                      icon: Icons.visibility_rounded,
                      color: _orange,
                    ),
                    _MenuIconButton(
                      tooltip: 'Edit',
                      onPressed: () => _edit(context, biz),
                      icon: Icons.edit_rounded,
                      color: _textSecondary,
                    ),
                    _MenuIconButton(
                      tooltip: 'Deactivate',
                      onPressed: () => biz.deactivateFood(item.id),
                      icon: Icons.delete_rounded,
                      color: const Color(0xFFEF4444),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
