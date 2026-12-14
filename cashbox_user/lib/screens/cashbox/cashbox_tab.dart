import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../models/transaction_model.dart';
import '../../services/shop_firestore_service.dart';

class CashBoxTab extends StatelessWidget {
  final String uid;
  const CashBoxTab({super.key, required this.uid});

  void _openCashEntry(BuildContext context, String category) {
    final l10n = context.read<LocaleProvider>();
    final shop = context.read<ShopFirestoreService>();
    final amtCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.t(category)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amtCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              autofocus: true,
              decoration: InputDecoration(labelText: l10n.t('amount')),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: noteCtrl,
              decoration: InputDecoration(labelText: l10n.t('note')),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.t('cancel')),
          ),
          FilledButton(
            onPressed: () async {
              final amount = double.tryParse(amtCtrl.text.trim()) ?? 0;
              if (amount <= 0) return;
              await shop.addCashTransaction(
                uid: uid,
                category: category,
                amount: amount,
                note: noteCtrl.text,
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(l10n.t('save')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.watch<LocaleProvider>();
    final shop = context.read<ShopFirestoreService>();

    return StreamBuilder<List<TransactionModel>>(
      stream: shop.watchRecentTransactions(uid, limit: 100),
      builder: (context, snap) {
        final txs = (snap.data ?? [])
            .where((t) =>
                t.category == 'cash_sale' ||
                t.category == 'income' ||
                t.category == 'expense')
            .toList();

        final now = DateTime.now();
        double todaySales = 0;
        double todayExpense = 0;

        for (final t in txs) {
          final isToday = t.createdAt.year == now.year &&
              t.createdAt.month == now.month &&
              t.createdAt.day == now.day;
          if (!isToday) continue;
          if (t.category == 'expense') {
            todayExpense += t.amount;
          } else {
            todaySales += t.amount;
          }
        }

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(l10n.t('today_sale'),
                                    style: TextStyle(color: Colors.grey.shade700)),
                                const SizedBox(height: 4),
                                Text(
                                  l10n.taka(todaySales),
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.receiveGreen,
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
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(l10n.t('today_expense'),
                                    style: TextStyle(color: Colors.grey.shade700)),
                                const SizedBox(height: 4),
                                Text(
                                  l10n.taka(todayExpense),
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.giveRed,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.receiveGreen),
                          onPressed: () => _openCashEntry(context, 'cash_sale'),
                          icon: const Icon(Icons.add_shopping_cart, size: 18),
                          label: Text(l10n.t('cash_sale')),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.giveRed),
                          onPressed: () => _openCashEntry(context, 'expense'),
                          icon: const Icon(Icons.money_off, size: 18),
                          label: Text(l10n.t('expense')),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: txs.isEmpty
                  ? Center(child: Text(l10n.t('no_data')))
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: txs.length,
                      itemBuilder: (_, i) {
                        final tx = txs[i];
                        final isExp = tx.category == 'expense';
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            title: Text(l10n.t(tx.category),
                                style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: Text(
                              '${DateFormat('dd MMM, hh:mm a').format(tx.createdAt)}'
                              '${tx.note.isNotEmpty ? ' • ${tx.note}' : ''}',
                            ),
                            trailing: Text(
                              '${isExp ? '-' : '+'}${l10n.taka(tx.amount)}',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isExp
                                    ? AppTheme.giveRed
                                    : AppTheme.receiveGreen,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}
