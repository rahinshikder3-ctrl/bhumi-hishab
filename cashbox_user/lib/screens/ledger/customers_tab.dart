import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../models/customer_model.dart';
import '../../services/shop_firestore_service.dart';
import 'customer_detail_screen.dart';

class CustomersTab extends StatefulWidget {
  final String uid;
  const CustomersTab({super.key, required this.uid});

  @override
  State<CustomersTab> createState() => _CustomersTabState();
}

class _CustomersTabState extends State<CustomersTab> {
  String _query = '';
  String _filter = 'all'; // 'all' | 'receivable' | 'payable'

  void _showAddCustomerDialog() {
    final l10n = context.read<LocaleProvider>();
    final shop = context.read<ShopFirestoreService>();
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final addrCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.t('add_customer')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(labelText: l10n.t('customer_name')),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(labelText: l10n.t('phone')),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: addrCtrl,
              decoration: InputDecoration(labelText: l10n.t('address')),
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
              if (nameCtrl.text.trim().isEmpty) return;
              await shop.addCustomer(
                uid: widget.uid,
                name: nameCtrl.text,
                phone: phoneCtrl.text,
                address: addrCtrl.text,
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

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _query = v.toLowerCase()),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: l10n.t('search_customer'),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                for (final f in ['all', 'receivable', 'payable'])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(l10n.t(f)),
                      selected: _filter == f,
                      onSelected: (_) => setState(() => _filter = f),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<CustomerModel>>(
              stream: shop.watchCustomers(widget.uid),
              builder: (context, snap) {
                var list = snap.data ?? [];
                if (_query.isNotEmpty) {
                  list = list
                      .where((c) =>
                          c.name.toLowerCase().contains(_query) ||
                          c.phone.contains(_query))
                      .toList();
                }
                if (_filter == 'receivable') {
                  list = list.where((c) => c.balance > 0).toList();
                } else if (_filter == 'payable') {
                  list = list.where((c) => c.balance < 0).toList();
                }

                if (list.isEmpty) {
                  return Center(child: Text(l10n.t('no_data')));
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: list.length,
                  itemBuilder: (_, i) {
                    final c = list[i];
                    final isRec = c.balance > 0;
                    final isPay = c.balance < 0;
                    final color = isRec
                        ? AppTheme.receiveGreen
                        : isPay
                            ? AppTheme.giveRed
                            : Colors.grey;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CustomerDetailScreen(
                              uid: widget.uid,
                              customer: c,
                            ),
                          ),
                        ),
                        leading: CircleAvatar(
                          backgroundColor: AppTheme.primary.withValues(alpha: 0.12),
                          child: Text(
                            c.name.isNotEmpty ? c.name[0].toUpperCase() : '?',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primary),
                          ),
                        ),
                        title: Text(c.name,
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(c.phone),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              l10n.taka(c.balance),
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: color),
                            ),
                            Text(
                              isRec
                                  ? l10n.t('receivable')
                                  : isPay
                                      ? l10n.t('payable')
                                      : l10n.t('settled'),
                              style: TextStyle(fontSize: 11, color: color),
                            ),
                          ],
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddCustomerDialog,
        icon: const Icon(Icons.person_add_alt_1),
        label: Text(l10n.t('add_customer')),
      ),
    );
  }
}
