import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../models/customer_model.dart';
import '../../services/shop_firestore_service.dart';
import '../../services/tagada_service.dart';

class GroupTagadaScreen extends StatelessWidget {
  final String uid;
  final String shopName;

  const GroupTagadaScreen({
    super.key,
    required this.uid,
    required this.shopName,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.watch<LocaleProvider>();
    final shop = context.read<ShopFirestoreService>();

    return Scaffold(
      appBar: AppBar(title: const Text('গ্রুপ তাগাদা')),
      body: StreamBuilder<List<CustomerModel>>(
        stream: shop.watchCustomers(uid),
        builder: (context, snap) {
          final dueList = (snap.data ?? []).where((c) => c.balance > 0).toList();
          if (dueList.isEmpty) {
            return const Center(child: Text('কারো কাছে বাকি পাওনা নেই'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: dueList.length,
            itemBuilder: (_, i) {
              final c = dueList[i];
              final msg = TagadaService.buildMessage(
                shopName: shopName,
                customerName: c.name,
                dueAmount: c.balance,
                isBangla: l10n.isBangla,
              );
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('${c.phone} • পাওনা: ${l10n.taka(c.balance)}'),
                  trailing: Wrap(
                    spacing: 4,
                    children: [
                      IconButton(
                        tooltip: 'SMS',
                        icon: const Icon(Icons.sms_outlined),
                        onPressed: () => TagadaService.sendSms(phone: c.phone, message: msg),
                      ),
                      IconButton(
                        tooltip: 'WhatsApp',
                        icon: const Icon(Icons.chat, color: Colors.green),
                        onPressed: () => TagadaService.sendWhatsApp(phone: c.phone, message: msg),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
