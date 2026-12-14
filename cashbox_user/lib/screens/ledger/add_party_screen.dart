import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/customer_model.dart';
import '../../services/shop_firestore_service.dart';

class AddPartyScreen extends StatefulWidget {
  final String uid;
  final CustomerModel? existing;

  const AddPartyScreen({
    super.key,
    required this.uid,
    this.existing,
  });

  @override
  State<AddPartyScreen> createState() => _AddPartyScreenState();
}

class _AddPartyScreenState extends State<AddPartyScreen> {
  late String _type;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _openingCtrl;
  String? _photoBase64;
  bool _saving = false;
  bool _loadingContacts = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _type = widget.existing?.type ?? 'customer';
    _nameCtrl = TextEditingController(text: widget.existing?.name ?? '');
    _phoneCtrl = TextEditingController(text: widget.existing?.phone ?? '');
    _openingCtrl = TextEditingController();
    _photoBase64 = widget.existing?.photoBase64;
    _nameCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _openingCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 256,
        maxHeight: 256,
        imageQuality: 65,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      setState(() => _photoBase64 = base64Encode(bytes));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ছবি নেওয়া যায়নি: $e')),
      );
    }
  }

  void _showPhotoPickerSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('ছবি যোগ করুন',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFCCFBF1),
                child: Icon(Icons.camera_alt_outlined, color: AppTheme.primary),
              ),
              title: const Text('ক্যামেরা দিয়ে ছবি তুলুন'),
              onTap: () {
                Navigator.pop(ctx);
                _pickPhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFFEF3C7),
                child: Icon(Icons.photo_library_outlined, color: AppTheme.accent),
              ),
              title: const Text('গ্যালারি থেকে বাছাই করুন'),
              onTap: () {
                Navigator.pop(ctx);
                _pickPhoto(ImageSource.gallery);
              },
            ),
            if (_photoBase64 != null)
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFFEE2E2),
                  child: Icon(Icons.delete_outline, color: AppTheme.giveRed),
                ),
                title: const Text('ছবি সরিয়ে দিন'),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _photoBase64 = null);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickFromPhonebook() async {
    if (_loadingContacts) return;
    setState(() => _loadingContacts = true);
    try {
      final granted = await FlutterContacts.requestPermission(readonly: true);
      if (!granted) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('ফোনবুক ব্যবহার করতে Contacts পারমিশন Allow করুন'),
          ),
        );
        return;
      }

      final contacts = await FlutterContacts.getContacts(withProperties: true);
      final withPhones = contacts.where((c) => c.phones.isNotEmpty).toList();
      if (!mounted) return;

      if (withPhones.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ফোনবুকে কোনো নম্বর পাওয়া যায়নি')),
        );
        return;
      }

      String search = '';
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setLocal) {
            final filtered = search.isEmpty
                ? withPhones
                : withPhones
                    .where((c) =>
                        c.displayName.toLowerCase().contains(search) ||
                        c.phones.any((p) => p.number.contains(search)))
                    .toList();
            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.78,
              maxChildSize: 0.94,
              builder: (_, scrollCtrl) => Column(
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Text(
                      'ফোনবুক থেকে বাছাই করুন',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    child: TextField(
                      onChanged: (v) => setLocal(() => search = v.toLowerCase()),
                      decoration: const InputDecoration(
                        hintText: 'নাম বা নম্বর দিয়ে খুঁজুন...',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView.separated(
                      controller: scrollCtrl,
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final c = filtered[i];
                        final phone = c.phones.first.number.replaceAll(RegExp(r'\s+'), '');
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppTheme.primary.withValues(alpha: 0.12),
                            child: Text(
                              c.displayName.isNotEmpty
                                  ? c.displayName.characters.first.toUpperCase()
                                  : '?',
                              style: const TextStyle(
                                color: AppTheme.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          title: Text(c.displayName,
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(phone),
                          onTap: () {
                            _nameCtrl.text = c.displayName;
                            _phoneCtrl.text = phone;
                            Navigator.pop(ctx);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );
    } finally {
      if (mounted) setState(() => _loadingContacts = false);
    }
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty || _saving) return;
    setState(() => _saving = true);
    try {
      final shop = context.read<ShopFirestoreService>();
      if (_isEdit) {
        await shop.updateCustomer(
          uid: widget.uid,
          customerId: widget.existing!.id,
          name: _nameCtrl.text,
          phone: _phoneCtrl.text,
          type: _type,
          photoBase64: _photoBase64,
        );
      } else {
        final opening = double.tryParse(_openingCtrl.text.trim()) ?? 0.0;
        await shop.addCustomer(
          uid: widget.uid,
          name: _nameCtrl.text,
          phone: _phoneCtrl.text,
          type: _type,
          openingBalance: opening,
          photoBase64: _photoBase64,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canSubmit = _nameCtrl.text.trim().isNotEmpty && !_saving;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: Colors.grey.shade200),
        ),
        title: Text(
          _isEdit ? 'কাস্টমার/সাপ্লায়ার এডিট' : 'নতুন কাস্টমার/সাপ্লায়ার',
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 19),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Avatar (Camera/Gallery) + Customer/Supplier/Employee Radio Row
                Row(
                  children: [
                    GestureDetector(
                      onTap: _showPhotoPickerSheet,
                      child: Stack(
                        children: [
                          CircleAvatar(
                            radius: 28,
                            backgroundColor: Colors.grey.shade200,
                            backgroundImage: _photoBase64 != null
                                ? MemoryImage(base64Decode(_photoBase64!))
                                : null,
                            child: _photoBase64 == null
                                ? const Icon(Icons.person, size: 34, color: Colors.white)
                                : null,
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.grey.shade300),
                              ),
                              child: const Icon(Icons.camera_alt_outlined,
                                  size: 13, color: Colors.black87),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _TypeRadioCard(
                        label: 'কাস্টমার',
                        selected: _type == 'customer',
                        onTap: () => setState(() => _type = 'customer'),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _TypeRadioCard(
                        label: 'সাপ্লায়ার',
                        selected: _type == 'supplier',
                        onTap: () => setState(() => _type = 'supplier'),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _TypeRadioCard(
                        label: 'কর্মচারী',
                        selected: _type == 'employee',
                        onTap: () => setState(() => _type = 'employee'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Real Phonebook Button
                InkWell(
                  onTap: _pickFromPhonebook,
                  borderRadius: BorderRadius.circular(28),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (_loadingContacts)
                          const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        else
                          const Icon(Icons.contact_phone_outlined,
                              color: Color(0xFF0F172A), size: 22),
                        const SizedBox(width: 10),
                        const Text(
                          'ফোনবুক থেকে যোগ করি',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Name Input
                TextField(
                  controller: _nameCtrl,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    hintText: 'নাম',
                    prefixIcon: const Icon(Icons.person_outline_rounded),
                    filled: true,
                    fillColor: Colors.white,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: AppTheme.primary, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Phone Input
                TextField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  textInputAction: _isEdit ? TextInputAction.done : TextInputAction.next,
                  decoration: InputDecoration(
                    hintText: 'মোবাইল নম্বর',
                    prefixIcon: const Icon(Icons.phone_outlined),
                    filled: true,
                    fillColor: Colors.white,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: AppTheme.primary, width: 1.5),
                    ),
                  ),
                ),

                if (!_isEdit) ...[
                  const SizedBox(height: 16),
                  TextField(
                    controller: _openingCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      hintText: _type == 'customer'
                          ? 'পূর্বের বাকি / জের (পাবো ৳) — ঐচ্ছিক'
                          : 'পূর্বের বাকি / জের (দেবো ৳) — ঐচ্ছিক',
                      prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
                      filled: true,
                      fillColor: Colors.white,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: AppTheme.primary, width: 1.5),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Bottom Full-Width Confirm Button
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: canSubmit ? _save : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    disabledBackgroundColor: AppTheme.primary.withValues(alpha: 0.25),
                    foregroundColor: Colors.white,
                    disabledForegroundColor: Colors.white,
                    shape: const StadiumBorder(),
                  ),
                  child: _saving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text(
                          'নিশ্চিত',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TypeRadioCard extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TypeRadioCard({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 11),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primary.withValues(alpha: 0.06) : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppTheme.primary : Colors.grey.shade300,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: selected ? AppTheme.primary : Colors.grey.shade600,
              size: 16,
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                  color: selected ? AppTheme.primary : const Color(0xFF334155),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
