import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/customer_model.dart';
import '../../models/transaction_model.dart';
import '../../models/user_model.dart';
import '../../services/pdf_report_service.dart';
import '../../services/shop_firestore_service.dart';
import 'add_party_screen.dart';
import 'due_detail_screen.dart';

class DueBookScreen extends StatefulWidget {
  final UserModel user;
  const DueBookScreen({super.key, required this.user});

  @override
  State<DueBookScreen> createState() => _DueBookScreenState();
}

class _DueBookScreenState extends State<DueBookScreen> {
  String _query = '';
  String _filter = 'all'; // 'all' | 'receivable' | 'payable' | 'customer' | 'supplier' | 'employee'
  String _sort = 'recent'; // 'recent' | 'amount' | 'name'

  void _showFilterSheet() {
    final options = <String, String>{
      'all': 'সব দেখুন',
      'receivable': 'শুধু পাবো',
      'payable': 'শুধু দিবো',
      'customer': 'শুধু কাস্টমার',
      'supplier': 'শুধু সাপ্লায়ার',
      'employee': 'শুধু কর্মচারী',
    };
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
            const Text('ফিল্টার করুন', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ...options.entries.map(
              (e) => ListTile(
                title: Text(e.value),
                trailing: _filter == e.key
                    ? const Icon(Icons.check_circle, color: AppTheme.primary)
                    : null,
                onTap: () {
                  setState(() => _filter = e.key);
                  Navigator.pop(ctx);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSortSheet() {
    final options = <String, String>{
      'recent': 'সর্বশেষ লেনদেন অনুযায়ী',
      'amount': 'বেশি টাকা অনুযায়ী',
      'name': 'নাম অনুযায়ী (A-Z)',
    };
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
            const Text('সাজান (Sort)', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ...options.entries.map(
              (e) => ListTile(
                title: Text(e.value),
                trailing: _sort == e.key
                    ? const Icon(Icons.check_circle, color: AppTheme.primary)
                    : null,
                onTap: () {
                  setState(() => _sort = e.key);
                  Navigator.pop(ctx);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openAllDueHistorySheet() {
    final shop = context.read<ShopFirestoreService>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        maxChildSize: 0.92,
        builder: (_, scrollCtrl) => Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'বাকির ইতিহাস (সব লেনদেন)',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: StreamBuilder<List<TransactionModel>>(
                stream: shop.watchRecentTransactions(widget.user.uid, limit: 100),
                builder: (context, snap) {
                  final list = (snap.data ?? [])
                      .where((tx) => tx.category == 'due_give' || tx.category == 'due_get')
                      .toList();
                  if (list.isEmpty) {
                    return const Center(child: Text('এখনো কোনো বাকির লেনদেন নেই'));
                  }
                  return ListView.separated(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.all(14),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final tx = list[i];
                      final isGive = tx.category == 'due_give';
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          tx.customerName ?? 'কাস্টমার',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          '${DateFormat('dd MMM yyyy, hh:mm a').format(tx.createdAt)}'
                          '${tx.note.isNotEmpty ? ' • ${tx.note}' : ''}',
                        ),
                        trailing: Text(
                          '${isGive ? 'দিয়েছি' : 'নিয়েছি'} ${tx.amount.toStringAsFixed(0)} ৳',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isGive ? AppTheme.giveRed : AppTheme.receiveGreen,
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showHelpDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('বাকির খাতা ব্যবহারবিধি'),
        content: const Text(
          '• যেকোনো কাস্টমার/সাপ্লায়ার/কর্মচারীর ওপর ক্লিক করলে তার বিস্তারিত বাকির বিবরণ, তারিখ অনুযায়ী রিপোর্ট এবং দিচ্ছি/নিচ্ছি বাটন পাবেন।\n'
          '• উপরের PDF বাটন থেকে পুরো বাকির খাতার রিপোর্ট ডাউনলোড বা শেয়ার করতে পারবেন।',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('বুঝেছি')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shop = context.read<ShopFirestoreService>();
    final shopName =
        widget.user.shopName.isNotEmpty ? widget.user.shopName : 'CashBox';

    return StreamBuilder<List<CustomerModel>>(
      stream: shop.watchCustomers(widget.user.uid),
      builder: (context, snap) {
        final all = snap.data ?? [];
        double totalReceivable = 0;
        double totalPayable = 0;
        int custCount = 0;
        int suppCount = 0;
        int empCount = 0;

        for (final c in all) {
          if (c.type == 'supplier') {
            suppCount++;
          } else if (c.type == 'employee') {
            empCount++;
          } else {
            custCount++;
          }
          if (c.balance > 0) totalReceivable += c.balance;
          if (c.balance < 0) totalPayable += c.balance.abs();
        }

        final net = totalReceivable - totalPayable;
        var list = List<CustomerModel>.from(all);

        if (_query.isNotEmpty) {
          list = list
              .where((c) =>
                  c.name.toLowerCase().contains(_query) || c.phone.contains(_query))
              .toList();
        }
        if (_filter == 'receivable') {
          list = list.where((c) => c.balance > 0).toList();
        } else if (_filter == 'payable') {
          list = list.where((c) => c.balance < 0).toList();
        } else if (_filter == 'customer' || _filter == 'supplier' || _filter == 'employee') {
          list = list.where((c) => c.type == _filter).toList();
        }

        if (_sort == 'amount') {
          list.sort((a, b) => b.balance.abs().compareTo(a.balance.abs()));
        } else if (_sort == 'name') {
          list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        }

        return Scaffold(
          backgroundColor: const Color(0xFFF6FBF9),
          appBar: AppBar(
            title: const Text('বাকির খাতা'),
            actions: [
              IconButton(
                tooltip: 'PDF রিপোর্ট',
                icon: const Icon(Icons.picture_as_pdf_outlined),
                onPressed: () => PdfReportService.shareShopSummary(
                  shopName: shopName,
                  customers: all,
                  transactions: const [],
                ),
              ),
              IconButton(
                tooltip: 'সাহায্য',
                icon: const Icon(Icons.help_outline_rounded),
                onPressed: _showHelpDialog,
              ),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(14),
                  children: [
                    // SUMMARY CARD
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x0D000000),
                            blurRadius: 8,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFEF2F2),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: AppTheme.giveRed.withValues(alpha: 0.25),
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      const Text(
                                        'পাবো',
                                        style: TextStyle(
                                          color: AppTheme.giveRed,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${totalReceivable.toStringAsFixed(0)} ৳',
                                        style: const TextStyle(
                                          color: AppTheme.giveRed,
                                          fontSize: 19,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFECFDF5),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: AppTheme.receiveGreen.withValues(alpha: 0.25),
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      const Text(
                                        'দিবো',
                                        style: TextStyle(
                                          color: AppTheme.receiveGreen,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${totalPayable.toStringAsFixed(0)} ৳',
                                        style: const TextStyle(
                                          color: AppTheme.receiveGreen,
                                          fontSize: 19,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          RichText(
                            textAlign: TextAlign.center,
                            text: TextSpan(
                              style: const TextStyle(fontSize: 14, color: Color(0xFF0F172A)),
                              children: [
                                TextSpan(
                                  text: net >= 0
                                      ? 'বাকী পাবো/দিবো হিসাবের পর সর্বমোট পাবো: '
                                      : 'বাকী পাবো/দিবো হিসাবের পর সর্বমোট দিবো: ',
                                ),
                                TextSpan(
                                  text: '${net.abs().toStringAsFixed(0)} ৳',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: net >= 0 ? AppTheme.giveRed : AppTheme.receiveGreen,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: _openAllDueHistorySheet,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.primary,
                              side: const BorderSide(color: AppTheme.primary),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            icon: const Icon(Icons.history_rounded, size: 19),
                            label: const Text(
                              'বাকির ইতিহাস',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // SEARCH + FILTER + SORT
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppTheme.primary.withValues(alpha: 0.6)),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    onChanged: (v) => setState(() => _query = v.toLowerCase()),
                                    decoration: const InputDecoration(
                                      hintText: 'খুঁজুন (নাম, মোবাইল)',
                                      prefixIcon: Icon(Icons.search),
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      filled: false,
                                      contentPadding: EdgeInsets.symmetric(vertical: 12),
                                    ),
                                  ),
                                ),
                                Container(width: 1, height: 24, color: Colors.grey.shade300),
                                TextButton.icon(
                                  onPressed: _showFilterSheet,
                                  icon: Icon(
                                    Icons.filter_alt_outlined,
                                    size: 18,
                                    color: _filter != 'all' ? AppTheme.primary : Colors.black87,
                                  ),
                                  label: Text(
                                    'ফিল্টার',
                                    style: TextStyle(
                                      color: _filter != 'all' ? AppTheme.primary : Colors.black87,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          onPressed: _showSortSheet,
                          icon: const Icon(Icons.sort_rounded, color: AppTheme.primary, size: 28),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // COUNT HEADER
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            'কাস্টমার ($custCount) / সাপ্লায়ার ($suppCount) / কর্মচারী ($empCount)',
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                          ),
                        ),
                        RichText(
                          text: const TextSpan(
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                            children: [
                              TextSpan(text: 'পাবো', style: TextStyle(color: AppTheme.giveRed)),
                              TextSpan(text: ' / ', style: TextStyle(color: Colors.black54)),
                              TextSpan(
                                  text: 'দিবো', style: TextStyle(color: AppTheme.receiveGreen)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // PARTY LIST
                    if (list.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 36),
                        child: Center(child: Text('কোনো কাস্টমার, সাপ্লায়ার বা কর্মচারী নেই')),
                      )
                    else
                      ...list.map((c) {
                        final isRec = c.balance > 0;
                        final isPay = c.balance < 0;
                        final color = isRec
                            ? AppTheme.giveRed
                            : isPay
                                ? AppTheme.receiveGreen
                                : AppTheme.giveRed;

                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => DueDetailScreen(
                                  uid: widget.user.uid,
                                  customer: c,
                                ),
                              ),
                            ),
                            leading: CircleAvatar(
                              backgroundColor: AppTheme.primary,
                              child: Text(
                                c.name.isNotEmpty ? c.name.characters.first : '?',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text(
                              '${c.phone.isNotEmpty ? '${c.phone}\n' : ''}'
                              '${DateFormat('dd MMM yyyy').format(c.updatedAt)} পর্যন্ত',
                              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                            ),
                            isThreeLine: c.phone.isNotEmpty,
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '${c.balance.abs().toStringAsFixed(0)} ৳',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: color,
                                  ),
                                ),
                                Text(
                                  c.typeLabelBn,
                                  style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                  ],
                ),
              ),

              // BOTTOM FULL-WIDTH + নতুন বাকি BUTTON
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
                  child: SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AddPartyScreen(uid: widget.user.uid),
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.add_circle_outline),
                      label: const Text(
                        'নতুন বাকি',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
