import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class SupportChatsTab extends StatelessWidget {
  const SupportChatsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('support_chats')
          .orderBy('updatedAt', descending: true)
          .snapshots(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) {
          return const Center(
            child: Text('এখনো কোনো ইউজার সাপোর্ট মেসেজ পাঠায়নি'),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(12),
          itemCount: docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (_, i) {
            final d = docs[i].data();
            final uid = docs[i].id;
            final shopName = (d['shopName'] ?? 'অজানা ইউজার').toString();
            final phone = (d['phone'] ?? '').toString();
            final lastMsg = (d['lastMessage'] ?? '').toString();
            final unread = d['unreadByAdmin'] == true;

            return Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: unread ? Colors.indigo : Colors.grey.shade200,
                  child: Icon(
                    Icons.support_agent,
                    color: unread ? Colors.white : Colors.black54,
                  ),
                ),
                title: Row(
                  children: [
                    Expanded(
                      child: Text(
                        shopName,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    if (unread)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'নতুন',
                          style: TextStyle(color: Colors.white, fontSize: 11),
                        ),
                      ),
                  ],
                ),
                subtitle: Text(
                  phone.isNotEmpty ? '$phone • $lastMsg' : lastMsg,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => _AdminSupportThreadScreen(
                      uid: uid,
                      shopName: shopName,
                      phone: phone,
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _AdminSupportThreadScreen extends StatefulWidget {
  final String uid;
  final String shopName;
  final String phone;

  const _AdminSupportThreadScreen({
    required this.uid,
    required this.shopName,
    required this.phone,
  });

  @override
  State<_AdminSupportThreadScreen> createState() => _AdminSupportThreadScreenState();
}

class _AdminSupportThreadScreenState extends State<_AdminSupportThreadScreen> {
  final _replyCtrl = TextEditingController();
  bool _sending = false;

  DocumentReference<Map<String, dynamic>> get _chatDoc =>
      FirebaseFirestore.instance.collection('support_chats').doc(widget.uid);

  @override
  void initState() {
    super.initState();
    _chatDoc.set({'unreadByAdmin': false}, SetOptions(merge: true));
  }

  @override
  void dispose() {
    _replyCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendReply() async {
    final text = _replyCtrl.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await _chatDoc.collection('messages').add({
        'sender': 'admin',
        'text': text,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await _chatDoc.set({
        'lastMessage': 'অ্যাডমিন: $text',
        'unreadByAdmin': false,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      _replyCtrl.clear();
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.shopName, style: const TextStyle(fontSize: 16)),
            if (widget.phone.isNotEmpty)
              Text(widget.phone, style: const TextStyle(fontSize: 12, color: Colors.white70)),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _chatDoc
                  .collection('messages')
                  .orderBy('createdAt', descending: false)
                  .snapshots(),
              builder: (context, snap) {
                final docs = snap.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Center(child: Text('কোনো মেসেজ নেই'));
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (_, i) {
                    final d = docs[i].data();
                    final isAdmin = d['sender'] == 'admin';
                    final ts = (d['createdAt'] as Timestamp?)?.toDate();
                    return Align(
                      alignment: isAdmin ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.76,
                        ),
                        decoration: BoxDecoration(
                          color: isAdmin ? const Color(0xFF1E3A8A) : Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              d['text'] ?? '',
                              style: TextStyle(
                                color: isAdmin ? Colors.white : Colors.black87,
                                fontSize: 14.5,
                              ),
                            ),
                            if (ts != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  DateFormat('hh:mm a').format(ts),
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: isAdmin ? Colors.white70 : Colors.black54,
                                  ),
                                ),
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
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _replyCtrl,
                      decoration: const InputDecoration(
                        hintText: 'ইউজারকে রিপ্লাই লিখুন...',
                      ),
                      onSubmitted: (_) => _sendReply(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _sending ? null : _sendReply,
                    child: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
