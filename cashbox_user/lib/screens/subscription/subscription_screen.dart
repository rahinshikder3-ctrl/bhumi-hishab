import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../models/app_config_model.dart';
import '../../models/subscription_request_model.dart';
import '../../models/user_model.dart';

class SubscriptionScreen extends StatefulWidget {
  final UserModel user;
  const SubscriptionScreen({super.key, required this.user});

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  String _planType = 'monthly';
  String _method = 'bkash';
  final _senderCtrl = TextEditingController();
  final _trxCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _senderCtrl.dispose();
    _trxCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit(AppConfigModel config) async {
    if (_senderCtrl.text.trim().length < 11 || _trxCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('সঠিক মোবাইল নম্বর ও TrxID দিন')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final amount = _planType == 'yearly' ? config.yearlyPrice : config.monthlyPrice;
      await FirebaseFirestore.instance.collection('subscription_requests').add({
        'uid': widget.user.uid,
        'shopName': widget.user.shopName,
        'phone': widget.user.phone,
        'planType': _planType,
        'amount': amount,
        'paymentMethod': _method,
        'senderNumber': _senderCtrl.text.trim(),
        'trxId': _trxCtrl.text.trim().toUpperCase(),
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
      _senderCtrl.clear();
      _trxCtrl.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('পেমেন্ট রিকোয়েস্ট জমা হয়েছে! অ্যাডমিন যাচাই করে অ্যাক্টিভ করবেন।'),
            backgroundColor: AppTheme.receiveGreen,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.watch<LocaleProvider>();
    final config = context.watch<AppConfigModel>();
    final payNumber = _method == 'bkash' ? config.bkashNumber : config.nagadNumber;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.t('subscription'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: AppTheme.primary,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.user.isProActive ? l10n.t('pro_plan') : l10n.t('free_plan'),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.user.isProActive && widget.user.planExpiry != null
                        ? 'মেয়াদ: ${widget.user.planExpiry!.toString().split(' ').first}'
                        : 'আনলিমিটেড PDF রিপোর্ট, তাগাদা ও ব্যাকআপের জন্য প্রো নিন',
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  label: Text('মাসিক (${l10n.taka(config.monthlyPrice)})'),
                  selected: _planType == 'monthly',
                  onSelected: (_) => setState(() => _planType = 'monthly'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ChoiceChip(
                  label: Text('বার্ষিক (${l10n.taka(config.yearlyPrice)})'),
                  selected: _planType == 'yearly',
                  onSelected: (_) => setState(() => _planType = 'yearly'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'bkash', label: Text('বিকাশ (bKash)')),
                      ButtonSegment(value: 'nagad', label: Text('নগদ (Nagad)')),
                    ],
                    selected: {_method},
                    onSelectionChanged: (s) => setState(() => _method = s.first),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Send Money নম্বর (${_method.toUpperCase()})'),
                    subtitle: Text(
                      payNumber.isEmpty ? 'অ্যাডমিন নম্বর সেট করেননি' : payNumber,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.copy),
                      onPressed: payNumber.isEmpty
                          ? null
                          : () {
                              Clipboard.setData(ClipboardData(text: payNumber));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('নম্বর কপি হয়েছে')),
                              );
                            },
                    ),
                  ),
                  TextField(
                    controller: _senderCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                        labelText: 'যে নম্বর থেকে টাকা পাঠিয়েছেন'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _trxCtrl,
                    decoration: const InputDecoration(labelText: 'Transaction ID (TrxID)'),
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: _submitting ? null : () => _submit(config),
                    child: _submitting
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text('ভেরিফিকেশনের জন্য জমা দিন'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('subscription_requests')
                .where('uid', isEqualTo: widget.user.uid)
                .orderBy('createdAt', descending: true)
                .snapshots(),
            builder: (context, snap) {
              final docs = snap.data?.docs ?? [];
              if (docs.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('আপনার রিকোয়েস্টসমূহ',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  ...docs.map((d) {
                    final r = SubscriptionRequestModel.fromFirestore(d);
                    return Card(
                      child: ListTile(
                        title: Text('${r.paymentMethod.toUpperCase()} • ${l10n.taka(r.amount)}'),
                        subtitle: Text('TrxID: ${r.trxId}'),
                        trailing: Chip(label: Text(r.status.toUpperCase())),
                      ),
                    );
                  }),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
