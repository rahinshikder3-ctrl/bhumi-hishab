import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/transaction_model.dart';
import '../../services/shop_firestore_service.dart';

class ExpenseBookScreen extends StatelessWidget {
  final String uid;
  const ExpenseBookScreen({super.key, required this.uid});

  void _addExpenseDialog(BuildContext context) {
    final shop = context.read<ShopFirestoreService>();
    final amtCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('নতুন খরচ যোগ করুন'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amtCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'খরচের পরিমাণ (৳)',
                prefixText: '৳ ',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(
                labelText: 'খরচের বিবরণ (যেমন: দোকান ভাড়া, চা-নাস্তা)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('বাতিল'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.giveRed),
            onPressed: () async {
              final amt = double.tryParse(amtCtrl.text.trim()) ?? 0;
              if (amt <= 0) return;
              await shop.addCashTransaction(
                uid: uid,
                category: 'expense',
                amount: amt,
                note: noteCtrl.text,
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('সেভ করুন'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shop = context.read<ShopFirestoreService>();
    final now = DateTime.now();

    return Scaffold(
      appBar: AppBar(title: const Text('খরচের খাতা')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addExpenseDialog(context),
        backgroundColor: AppTheme.giveRed,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('নতুন খরচ', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: StreamBuilder<List<TransactionModel>>(
        stream: shop.watchRecentTransactions(uid, limit: 150),
        builder: (context, snap) {
          final expenses =
              (snap.data ?? []).where((tx) => tx.category == 'expense').toList();

          double todayExpense = 0;
          double totalExpense = 0;
          for (final tx in expenses) {
            totalExpense += tx.amount;
            if (tx.createdAt.year == now.year &&
                tx.createdAt.month == now.month &&
                tx.createdAt.day == now.day) {
              todayExpense += tx.amount;
            }
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Card(
                      color: const Color(0xFFFEF2F2),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('আজকের খরচ',
                                style: TextStyle(color: Colors.black54, fontSize: 13)),
                            const SizedBox(height: 4),
                            Text(
                              '৳${todayExpense.toStringAsFixed(0)}',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.giveRed,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Card(
                      color: const Color(0xFFF8FAFC),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('মোট খরচ',
                                style: TextStyle(color: Colors.black54, fontSize: 13)),
                            const SizedBox(height: 4),
                            Text(
                              '৳${totalExpense.toStringAsFixed(0)}',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'খরচের তালিকা',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 8),
              if (expenses.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(28),
                    child: Center(
                      child: Text('এখনো কোনো খরচ যোগ করা হয়নি'),
                    ),
                  ),
                )
              else
                ...expenses.map(
                  (tx) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppTheme.giveRed.withValues(alpha: 0.12),
                        child: const Icon(Icons.money_off_rounded, color: AppTheme.giveRed),
                      ),
                      title: Text(
                        tx.note.isEmpty ? 'দোকানের খরচ' : tx.note,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(DateFormat('dd MMM yyyy, hh:mm a').format(tx.createdAt)),
                      trailing: Text(
                        '-৳${tx.amount.toStringAsFixed(0)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: AppTheme.giveRed,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
