import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/business_note_model.dart';
import '../../services/shop_firestore_service.dart';

class BusinessNotesScreen extends StatelessWidget {
  final String uid;
  const BusinessNotesScreen({super.key, required this.uid});

  void _addDialog(BuildContext context) {
    final titleCtrl = TextEditingController();
    final contentCtrl = TextEditingController();
    final shop = context.read<ShopFirestoreService>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('নতুন ব্যবসার নোট'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'শিরোনাম'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: contentCtrl,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'বিস্তারিত নোট'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('বাতিল')),
          FilledButton(
            onPressed: () async {
              if (titleCtrl.text.trim().isEmpty) return;
              await shop.addNote(uid, titleCtrl.text, contentCtrl.text);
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
    return Scaffold(
      appBar: AppBar(title: const Text('ব্যবসার নোট')),
      body: StreamBuilder<List<BusinessNoteModel>>(
        stream: shop.watchNotes(uid),
        builder: (context, snap) {
          final notes = snap.data ?? [];
          if (notes.isEmpty) {
            return const Center(child: Text('কোনো ব্যবসার নোট নেই'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: notes.length,
            itemBuilder: (_, i) {
              final n = notes[i];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(n.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(n.content),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () => shop.deleteNote(uid, n.id),
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addDialog(context),
        icon: const Icon(Icons.note_add_outlined),
        label: const Text('নতুন নোট'),
      ),
    );
  }
}
