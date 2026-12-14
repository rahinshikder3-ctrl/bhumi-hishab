import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/customer_model.dart';
import '../../models/user_model.dart';
import '../../services/shop_firestore_service.dart';

class DuePaymentDateScreen extends StatefulWidget {
  final String uid;
  final CustomerModel customer;

  const DuePaymentDateScreen({
    super.key,
    required this.uid,
    required this.customer,
  });

  @override
  State<DuePaymentDateScreen> createState() => _DuePaymentDateScreenState();
}

class _DuePaymentDateScreenState extends State<DuePaymentDateScreen> {
  late DateTime _dueDate;
  late bool _notifyDue;
  late bool _smsSelf;
  late bool _smsCustomer;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _dueDate = widget.customer.dueDate ?? DateTime.now().add(const Duration(days: 3));
    _notifyDue = widget.customer.notifyDue;
    _smsSelf = widget.customer.smsSelf;
    _smsCustomer = widget.customer.smsCustomer;
  }

  Future<void> _pickDueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (picked != null) {
      setState(() => _dueDate = picked);
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await context.read<ShopFirestoreService>().updateCustomerDueSettings(
            uid: widget.uid,
            customerId: widget.customer.id,
            dueDate: _dueDate,
            notifyDue: _notifyDue,
            smsSelf: _smsSelf,
            smsCustomer: _smsCustomer,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('বাকি পরিশোধের তারিখ সেভ হয়েছে!'),
            backgroundColor: AppTheme.primary,
          ),
        );
        Navigator.pop(context);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserModel?>();
    final smsLeft = user?.smsCredits ?? 10;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('বাকি পরিশোধের তারিখ'),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                InkWell(
                  onTap: _pickDueDate,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.primary.withValues(alpha: 0.4)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'বাকী পরিশোধের তারিখঃ ${DateFormat('dd MMMM yyyy').format(_dueDate)}',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ),
                        const Icon(Icons.edit_calendar_outlined, color: AppTheme.primary),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                _ToggleCard(
                  label: 'বাকির নোটিফিকেশন পেতে চান?',
                  value: _notifyDue,
                  onChanged: (v) => setState(() => _notifyDue = v),
                ),
                const SizedBox(height: 10),
                _ToggleCard(
                  label: 'আপনি মেসেজ পেতে চান?',
                  value: _smsSelf,
                  onChanged: (v) => setState(() => _smsSelf = v),
                ),
                const SizedBox(height: 10),
                _ToggleCard(
                  label: 'কাস্টমারকে মেসেজ পাঠাতে চান?',
                  value: _smsCustomer,
                  onChanged: (v) => setState(() => _smsCustomer = v),
                ),
                const SizedBox(height: 22),
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'এসএমএস অবশিষ্ট: $smsLeft',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _saving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text(
                          'সেভ করুন',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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

class _ToggleCard extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleCard({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(color: Color(0x0A000000), blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
            ),
          ),
          Switch(
            value: value,
            activeThumbColor: AppTheme.primary,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
