import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class BannerAdsTab extends StatefulWidget {
  const BannerAdsTab({super.key});

  @override
  State<BannerAdsTab> createState() => _BannerAdsTabState();
}

class _BannerAdsTabState extends State<BannerAdsTab> {
  final _titleCtrl = TextEditingController();
  final _imgCtrl = TextEditingController();
  final _linkCtrl = TextEditingController();
  final _db = FirebaseFirestore.instance;
  bool _alsoPushToInbox = true;

  DocumentReference<Map<String, dynamic>> get _configDoc =>
      _db.collection('app_config').doc('global');

  @override
  void dispose() {
    _titleCtrl.dispose();
    _imgCtrl.dispose();
    _linkCtrl.dispose();
    super.dispose();
  }

  Future<void> _updateConfig(Map<String, dynamic> patch) async {
    await _configDoc.set(patch, SetOptions(merge: true));
  }

  Future<void> _addBanner() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) return;
    final img = _imgCtrl.text.trim();
    final link = _linkCtrl.text.trim();

    final batch = _db.batch();
    final adRef = _db.collection('banner_ads').doc();
    batch.set(adRef, {
      'title': title,
      'imageUrl': img,
      'clickUrl': link,
      'active': true,
      'createdAt': FieldValue.serverTimestamp(),
    });

    if (_alsoPushToInbox) {
      final noticeRef = _db.collection('notices').doc();
      batch.set(noticeRef, {
        'title': 'নতুন অফার: $title',
        'body': link.isNotEmpty ? '$title\nবিস্তারিত: $link' : title,
        'type': 'banner_ad',
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();
    _titleCtrl.clear();
    _imgCtrl.clear();
    _linkCtrl.clear();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_alsoPushToInbox
              ? 'ব্যানার অ্যাড পাবলিশ ও ইউজার ইনবক্সে পাঠানো হয়েছে!'
              : 'নতুন ব্যানার অ্যাড পাবলিশ হয়েছে!'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // GLOBAL BANNER AD ON/OFF & POSITION CONTROL
        StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: _configDoc.snapshots(),
          builder: (context, snap) {
            final data = snap.data?.data() ?? {};
            final enabled = data['enableBannerAds'] ?? true;
            final position = (data['bannerPosition'] ?? 'top').toString();

            return Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'ব্যানার অ্যাড স্লাইডার চালু রাখুন',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                        ),
                        Switch(
                          value: enabled,
                          onChanged: (v) => _updateConfig({'enableBannerAds': v}),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Text(
                          'অ্যাডের অবস্থান:',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SegmentedButton<String>(
                            segments: const [
                              ButtonSegment(value: 'top', label: Text('হোমের উপরে')),
                              ButtonSegment(value: 'bottom', label: Text('হোমের নিচে')),
                            ],
                            selected: {position == 'bottom' ? 'bottom' : 'top'},
                            onSelectionChanged: (s) =>
                                _updateConfig({'bannerPosition': s.first}),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 12),

        // ADD NEW BANNER AD FORM
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  '+ নতুন ইমেজ ব্যানার অ্যাড যুক্ত করুন',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _titleCtrl,
                  decoration: const InputDecoration(labelText: 'ব্যানার শিরোনাম'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _imgCtrl,
                  decoration: const InputDecoration(labelText: 'ছবির লিংক / Image URL (ঐচ্ছিক)'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _linkCtrl,
                  decoration: const InputDecoration(
                    labelText: 'ক্লিক লিংক (যেমন: https://facebook.com/...)',
                  ),
                ),
                const SizedBox(height: 6),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _alsoPushToInbox,
                  onChanged: (v) => setState(() => _alsoPushToInbox = v ?? true),
                  title: const Text(
                    'ইউজারের ইনবক্সেও নোটিশ পাঠান',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(height: 6),
                FilledButton.icon(
                  onPressed: _addBanner,
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: const Text('ব্যানার অ্যাড পাবলিশ করুন'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // LIVE LIST OF PUBLISHED BANNERS
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _db
              .collection('banner_ads')
              .orderBy('createdAt', descending: true)
              .snapshots(),
          builder: (context, snap) {
            final docs = snap.data?.docs ?? [];
            if (docs.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('এখনো কোনো ব্যানার অ্যাড নেই'),
                ),
              );
            }
            return Column(
              children: docs.map((doc) {
                final d = doc.data();
                final active = d['active'] ?? true;
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text(
                      (d['title'] ?? '').toString(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      (d['clickUrl'] ?? '').toString().isEmpty
                          ? 'কোনো ক্লিক লিংক নেই'
                          : (d['clickUrl'] ?? '').toString(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Switch(
                          value: active,
                          onChanged: (v) => doc.reference.update({'active': v}),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                          onPressed: () => doc.reference.delete(),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}
