import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/admin_auth_service.dart';
import '../services/admin_firestore_service.dart';
import 'banner_ads_tab.dart';
import 'support_chats_tab.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = const [
      _OverviewTab(),
      _UsersTab(),
      _PaymentsTab(),
      _ControlsTab(),
      SupportChatsTab(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('ক্যাশবক্স অ্যাডমিন (CashBox Admin)'),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => Scaffold(
                  appBar: AppBar(title: const Text('ব্যানার অ্যাড স্লাইডার')),
                  body: const BannerAdsTab(),
                ),
              ),
            ),
            icon: const Icon(Icons.photo_library_outlined, color: Colors.amber, size: 19),
            label: const Text('ব্যানার অ্যাড',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout),
            onPressed: () => context.read<AdminAuthService>().signOut(),
          ),
        ],
      ),
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.analytics), label: 'ড্যাশবোর্ড'),
          NavigationDestination(icon: Icon(Icons.people), label: 'ইউজার'),
          NavigationDestination(icon: Icon(Icons.payments), label: 'পেমেন্ট'),
          NavigationDestination(icon: Icon(Icons.tune), label: 'কন্ট্রোল'),
          NavigationDestination(icon: Icon(Icons.support_agent), label: 'সাপোর্ট'),
        ],
      ),
    );
  }
}

class _OverviewTab extends StatelessWidget {
  const _OverviewTab();

  @override
  Widget build(BuildContext context) {
    final db = context.read<AdminFirestoreService>();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: db.watchUsers(),
          builder: (context, snap) {
            final docs = snap.data?.docs ?? [];
            final total = docs.length;
            final pro = docs.where((d) => d.data()['plan'] == 'pro').length;
            final blocked = docs.where((d) => d.data()['status'] == 'blocked').length;

            return GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.5,
              children: [
                _StatTile('মোট ইউজার', '$total', Colors.indigo),
                _StatTile('প্রো ইউজার', '$pro', Colors.green),
                _StatTile('ব্লকড ইউজার', '$blocked', Colors.red),
                StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: db.watchPendingPayments(),
                  builder: (_, pSnap) => _StatTile(
                    'পেন্ডিং পেমেন্ট',
                    '${pSnap.data?.docs.length ?? 0}',
                    Colors.orange,
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String count;
  final Color color;
  const _StatTile(this.label, this.count, this.color);

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(label, style: TextStyle(color: Colors.grey.shade700)),
            const SizedBox(height: 6),
            Text(count,
                style: TextStyle(
                    fontSize: 26, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }
}

class _UsersTab extends StatelessWidget {
  const _UsersTab();

  @override
  Widget build(BuildContext context) {
    final db = context.read<AdminFirestoreService>();
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: db.watchUsers(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) return const Center(child: Text('কোনো ইউজার নেই'));

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (_, i) {
            final doc = docs[i];
            final data = doc.data();
            final isBlocked = data['status'] == 'blocked';
            final isPro = data['plan'] == 'pro';

            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text(data['shopName'] ?? 'Unnamed Shop',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                    '${data['name'] ?? ''} • ${data['phone'] ?? ''}\nপ্ল্যান: ${isPro ? 'PRO' : 'FREE'}'),
                isThreeLine: true,
                trailing: Wrap(
                  spacing: 4,
                  children: [
                    IconButton(
                      tooltip: isPro ? 'Set Free' : 'Grant 30d Pro',
                      icon: Icon(Icons.workspace_premium,
                          color: isPro ? Colors.amber : Colors.grey),
                      onPressed: () => db.updateUserPlan(
                        uid: doc.id,
                        plan: isPro ? 'free' : 'pro',
                        planExpiry: isPro
                            ? null
                            : DateTime.now().add(const Duration(days: 30)),
                      ),
                    ),
                    Switch(
                      value: !isBlocked,
                      onChanged: (active) =>
                          db.setUserStatus(doc.id, active ? 'active' : 'blocked'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _PaymentsTab extends StatelessWidget {
  const _PaymentsTab();

  @override
  Widget build(BuildContext context) {
    final db = context.read<AdminFirestoreService>();
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: db.watchPendingPayments(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) {
          return const Center(child: Text('কোনো পেন্ডিং পেমেন্ট রিকোয়েস্ট নেই'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (_, i) {
            final doc = docs[i];
            final d = doc.data();
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${d['shopName']} (${d['phone']})',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text(
                        '${(d['paymentMethod'] ?? '').toString().toUpperCase()} • ৳${d['amount']} (${d['planType']})'),
                    Text('Sender: ${d['senderNumber']} • TrxID: ${d['trxId']}',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                                backgroundColor: Colors.green),
                            onPressed: () => db.approvePayment(
                              requestId: doc.id,
                              uid: d['uid'],
                              planType: d['planType'] ?? 'monthly',
                            ),
                            child: const Text('Approve'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => db.rejectPayment(doc.id),
                            child: const Text('Reject',
                                style: TextStyle(color: Colors.red)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _ControlsTab extends StatefulWidget {
  const _ControlsTab();

  @override
  State<_ControlsTab> createState() => _ControlsTabState();
}

class _ControlsTabState extends State<_ControlsTab> {
  final _bkashCtrl = TextEditingController();
  final _nagadCtrl = TextEditingController();
  final _bannerBnCtrl = TextEditingController();
  final _bannerEnCtrl = TextEditingController();
  bool _loaded = false;

  @override
  void dispose() {
    _bkashCtrl.dispose();
    _nagadCtrl.dispose();
    _bannerBnCtrl.dispose();
    _bannerEnCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final db = context.read<AdminFirestoreService>();
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: db.watchGlobalConfig(),
      builder: (context, snap) {
        final data = snap.data?.data() ?? {};
        if (!_loaded && snap.hasData) {
          _bkashCtrl.text = data['bkashNumber'] ?? '';
          _nagadCtrl.text = data['nagadNumber'] ?? '';
          _bannerBnCtrl.text = data['bannerTextBn'] ?? '';
          _bannerEnCtrl.text = data['bannerTextEn'] ?? '';
          _loaded = true;
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('রিমোট ফিচার কন্ট্রোল',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            SwitchListTile(
              title: const Text('মেইনটেন্যান্স মোড (অ্যাপ সাময়িক বন্ধ)'),
              value: data['maintenanceMode'] ?? false,
              onChanged: (v) => db.updateGlobalConfig({'maintenanceMode': v}),
            ),
            SwitchListTile(
              title: const Text('স্টক ম্যানেজমেন্ট ফিচার'),
              value: data['enableStock'] ?? true,
              onChanged: (v) => db.updateGlobalConfig({'enableStock': v}),
            ),
            SwitchListTile(
              title: const Text('PDF রিপোর্ট ফিচার'),
              value: data['enablePdfReport'] ?? true,
              onChanged: (v) => db.updateGlobalConfig({'enablePdfReport': v}),
            ),
            SwitchListTile(
              title: const Text('SMS / WhatsApp তাগাদা'),
              value: data['enableTagada'] ?? true,
              onChanged: (v) => db.updateGlobalConfig({'enableTagada': v}),
            ),
            SwitchListTile(
              title: const Text('সাবস্ক্রিপশন প্যাকেজ'),
              value: data['enableSubscriptions'] ?? true,
              onChanged: (v) => db.updateGlobalConfig({'enableSubscriptions': v}),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _bkashCtrl,
              decoration: const InputDecoration(labelText: 'বিকাশ নম্বর'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _nagadCtrl,
              decoration: const InputDecoration(labelText: 'নগদ নম্বর'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _bannerBnCtrl,
              decoration: const InputDecoration(labelText: 'হোম ব্যানার নোটিশ (বাংলা)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _bannerEnCtrl,
              decoration: const InputDecoration(labelText: 'Home Banner Notice (English)'),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () async {
                await db.updateGlobalConfig({
                  'bkashNumber': _bkashCtrl.text.trim(),
                  'nagadNumber': _nagadCtrl.text.trim(),
                  'bannerTextBn': _bannerBnCtrl.text.trim(),
                  'bannerTextEn': _bannerEnCtrl.text.trim(),
                });
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('সেটিংস আপডেট হয়েছে!')),
                  );
                }
              },
              child: const Text('সেটিংস সেভ করুন'),
            ),
          ],
        );
      },
    );
  }
}
