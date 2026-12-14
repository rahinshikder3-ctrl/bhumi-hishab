import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../models/customer_model.dart';
import '../../models/transaction_model.dart';
import '../../models/user_model.dart';
import '../../services/pdf_report_service.dart';
import '../../services/shop_firestore_service.dart';
import '../../services/tagada_service.dart';
import 'add_party_screen.dart';
import 'due_payment_date_screen.dart';

class DueDetailScreen extends StatefulWidget {
  final String uid;
  final CustomerModel customer;

  const DueDetailScreen({
    super.key,
    required this.uid,
    required this.customer,
  });

  @override
  State<DueDetailScreen> createState() => _DueDetailScreenState();
}

class _DueDetailScreenState extends State<DueDetailScreen> {
  String _rangeMode = 'year'; // 'day' | 'month' | 'year' | 'all' | 'custom'
  DateTime _anchorDate = DateTime.now();
  DateTimeRange? _customRange;

  DateTimeRange? _activeRange() {
    if (_rangeMode == 'all') return null;
    if (_rangeMode == 'custom' && _customRange != null) return _customRange;
    if (_rangeMode == 'day') {
      final start = DateTime(_anchorDate.year, _anchorDate.month, _anchorDate.day);
      final end = DateTime(_anchorDate.year, _anchorDate.month, _anchorDate.day, 23, 59, 59);
      return DateTimeRange(start: start, end: end);
    }
    if (_rangeMode == 'month') {
      final start = DateTime(_anchorDate.year, _anchorDate.month, 1);
      final end = DateTime(_anchorDate.year, _anchorDate.month + 1, 0, 23, 59, 59);
      return DateTimeRange(start: start, end: end);
    }
    final start = DateTime(_anchorDate.year, 1, 1);
    final end = DateTime(_anchorDate.year, 12, 31, 23, 59, 59);
    return DateTimeRange(start: start, end: end);
  }

  String _rangeLabel() {
    if (_rangeMode == 'all') return 'সব সময়ের হিসাব';
    final r = _activeRange()!;
    if (_rangeMode == 'day') {
      return DateFormat('dd MMM, yyyy').format(r.start);
    }
    return '${DateFormat('dd MMM, yy').format(r.start)} - ${DateFormat('dd MMM, yy').format(r.end)}';
  }

  void _shiftPeriod(int dir) {
    setState(() {
      if (_rangeMode == 'day') {
        _anchorDate = _anchorDate.add(Duration(days: dir));
      } else if (_rangeMode == 'month') {
        _anchorDate = DateTime(_anchorDate.year, _anchorDate.month + dir, 1);
      } else if (_rangeMode == 'year') {
        _anchorDate = DateTime(_anchorDate.year + dir, 1, 1);
      }
    });
  }

  Future<void> _pickCustomRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: _customRange ??
          DateTimeRange(
            start: DateTime.now().subtract(const Duration(days: 30)),
            end: DateTime.now(),
          ),
    );
    if (picked != null) {
      setState(() {
        _customRange = picked;
        _rangeMode = 'custom';
      });
    }
  }

  void _openTagadaOptions(CustomerModel party, UserModel? user) {
    final l10n = context.read<LocaleProvider>();
    final shopName = user?.shopName.isNotEmpty == true ? user!.shopName : 'CashBox';
    final msg = TagadaService.buildMessage(
      shopName: shopName,
      customerName: party.name,
      dueAmount: party.balance.abs(),
      isBangla: l10n.isBangla,
    );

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
            const Text('বাকির তাগাদা পাঠান',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFCCFBF1),
                child: Icon(Icons.sms_outlined, color: AppTheme.primary),
              ),
              title: const Text('SMS তাগাদা পাঠান'),
              onTap: () {
                Navigator.pop(ctx);
                TagadaService.sendSms(phone: party.phone, message: msg);
              },
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFDCFCE7),
                child: Icon(Icons.chat, color: Colors.green),
              ),
              title: const Text('WhatsApp-এ পাঠান'),
              onTap: () {
                Navigator.pop(ctx);
                TagadaService.sendWhatsApp(phone: party.phone, message: msg);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _openQuickEntrySheet(CustomerModel party, {required bool isGive}) {
    final amtCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final shop = context.read<ShopFirestoreService>();
    bool saving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isGive ? 'দিচ্ছি (বাকি দিলাম)' : 'নিচ্ছি (টাকা পেলাম)',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isGive ? AppTheme.giveRed : AppTheme.receiveGreen,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amtCtrl,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'টাকার পরিমাণ *',
                  prefixText: '৳ ',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(labelText: 'নোট / বিবরণ (ঐচ্ছিক)'),
              ),
              const SizedBox(height: 14),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: isGive ? AppTheme.giveRed : AppTheme.receiveGreen,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: saving
                    ? null
                    : () async {
                        final amt = double.tryParse(amtCtrl.text.trim()) ?? 0;
                        if (amt <= 0) return;
                        setLocal(() => saving = true);
                        await shop.addLedgerTransaction(
                          uid: widget.uid,
                          customer: party,
                          isGive: isGive,
                          amount: amt,
                          note: noteCtrl.text,
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                child: const Text(
                  'নিশ্চিত করুন',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(CustomerModel party) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ডিলিট করবেন?'),
        content: Text('"${party.name}"-কে তালিকা থেকে মুছে ফেলতে চান?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('না')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.giveRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('ডিলিট করুন'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await context.read<ShopFirestoreService>().deleteCustomer(widget.uid, party.id);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shop = context.read<ShopFirestoreService>();
    final user = context.watch<UserModel?>();
    final shopName = user?.shopName.isNotEmpty == true ? user!.shopName : 'CashBox';

    return StreamBuilder<CustomerModel?>(
      stream: shop.watchSingleCustomer(widget.uid, widget.customer.id),
      initialData: widget.customer,
      builder: (context, custSnap) {
        final party = custSnap.data ?? widget.customer;
        final isRec = party.balance > 0;
        final isPay = party.balance < 0;
        final balText = isRec
            ? 'পাবো: ${party.balance.toStringAsFixed(0)} ৳'
            : isPay
                ? 'দিবো: ${party.balance.abs().toStringAsFixed(0)} ৳'
                : 'পরিশোধিত: ০ ৳';
        final balColor = isRec
            ? AppTheme.giveRed
            : isPay
                ? AppTheme.receiveGreen
                : AppTheme.primary;

        return StreamBuilder<List<TransactionModel>>(
          stream: shop.watchCustomerTransactions(widget.uid, party.id),
          builder: (context, txSnap) {
            final allTxs = txSnap.data ?? [];
            final range = _activeRange();
            final filteredTxs = range == null
                ? allTxs
                : allTxs
                    .where((tx) =>
                        !tx.createdAt.isBefore(range.start) &&
                        !tx.createdAt.isAfter(range.end))
                    .toList();

            // Compute running balance chronologically
            final asc = filteredTxs.reversed.toList();
            double running = 0;
            final rows = <Map<String, dynamic>>[];
            double sumGot = 0;
            double sumGave = 0;

            for (final tx in asc) {
              final isGive = tx.category == 'due_give';
              if (isGive) {
                sumGave += tx.amount;
                running += tx.amount;
              } else {
                sumGot += tx.amount;
                running -= tx.amount;
              }
              rows.add({'tx': tx, 'running': running});
            }

            return Scaffold(
              backgroundColor: Colors.white,
              appBar: AppBar(
                title: const Text('বাকির বিবরণ'),
                actions: [
                  IconButton(
                    tooltip: 'PDF',
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    onPressed: () => PdfReportService.shareCustomerStatement(
                      shopName: shopName,
                      shopPhone: user?.phone ?? '',
                      customer: party,
                      transactions: filteredTxs,
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (v) async {
                      if (v == 'edit') {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AddPartyScreen(uid: widget.uid, existing: party),
                          ),
                        );
                      } else if (v == 'delete') {
                        await _confirmDelete(party);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('এডিট')),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('ডিলিট', style: TextStyle(color: AppTheme.giveRed)),
                      ),
                    ],
                  ),
                ],
              ),
              body: Column(
                children: [
                  // TOP PARTY INFO CARD
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF6FBF9),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppTheme.primary.withValues(alpha: 0.25)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${party.name} (${party.typeLabelBn})',
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (party.phone.isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    party.phone,
                                    style: TextStyle(color: Colors.grey.shade700, fontSize: 14),
                                  ),
                                ],
                                const SizedBox(height: 4),
                                Text(
                                  balText,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: balColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (party.phone.isNotEmpty) ...[
                            IconButton(
                              icon: const Icon(Icons.call_outlined, color: Color(0xFF334155)),
                              onPressed: () =>
                                  launchUrl(Uri(scheme: 'tel', path: party.phone.trim())),
                            ),
                            IconButton(
                              icon: const Icon(Icons.sms_outlined, color: Color(0xFF334155)),
                              onPressed: () => _openTagadaOptions(party, user),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  // DUE PAYMENT DATE BAR
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: InkWell(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => DuePaymentDateScreen(uid: widget.uid, customer: party),
                        ),
                      ),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0FDFA),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.primary.withValues(alpha: 0.5)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                party.dueDate != null
                                    ? 'বাকী পরিশোধের তারিখঃ ${DateFormat('yyyy-MM-dd').format(party.dueDate!)}'
                                    : 'বাকী পরিশোধের তারিখ সেট করুন',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                            ),
                            const Icon(Icons.settings_outlined, color: Color(0xFF334155)),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // SEND TAGADA LINK
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => _openTagadaOptions(party, user),
                        icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                        label: const Text(
                          'বাকির তাগাদা পাঠান',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                      ),
                    ),
                  ),

                  // DATE RANGE SELECTOR BAR
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.chevron_left, color: Colors.white),
                            onPressed: _rangeMode == 'all' ? null : () => _shiftPeriod(-1),
                          ),
                          Expanded(
                            child: Text(
                              _rangeLabel(),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.chevron_right, color: Colors.white),
                            onPressed: _rangeMode == 'all' ? null : () => _shiftPeriod(1),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // 5 FILTER CHIPS
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      children: [
                        for (final item in const [
                          ['day', 'দিন'],
                          ['month', 'মাস'],
                          ['year', 'বছর'],
                          ['all', 'সব সময়'],
                        ])
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text(item[1]),
                              selected: _rangeMode == item[0],
                              selectedColor: AppTheme.primary,
                              labelStyle: TextStyle(
                                color: _rangeMode == item[0] ? Colors.white : Colors.black87,
                                fontWeight: FontWeight.w600,
                              ),
                              onSelected: (_) => setState(() => _rangeMode = item[0]),
                            ),
                          ),
                        ActionChip(
                          avatar: const Icon(Icons.date_range, size: 16),
                          label: const Text('কাস্টম'),
                          backgroundColor:
                              _rangeMode == 'custom' ? AppTheme.accent.withValues(alpha: 0.25) : null,
                          onPressed: _pickCustomRange,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),

                  // 4-COLUMN TABLE HEADER
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    color: const Color(0xFFF8FAFC),
                    child: const Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: Text('বাকির ইতিহাস',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text('নিয়েছি',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12.5,
                                  color: AppTheme.receiveGreen)),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text('দিয়েছি',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12.5,
                                  color: AppTheme.giveRed)),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text('ব্যালেন্স',
                              textAlign: TextAlign.end,
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
                        ),
                      ],
                    ),
                  ),

                  // LEDGER ROWS
                  Expanded(
                    child: rows.isEmpty
                        ? const Center(child: Text('এই সময়ে কোনো লেনদেন নেই'))
                        : ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            itemCount: rows.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 6),
                            itemBuilder: (_, i) {
                              final row = rows[rows.length - 1 - i];
                              final tx = row['tx'] as TransactionModel;
                              final run = row['running'] as double;
                              final isGive = tx.category == 'due_give';

                              return Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: Colors.grey.shade200),
                                ),
                                child: IntrinsicHeight(
                                  child: Row(
                                    children: [
                                      Expanded(
                                        flex: 3,
                                        child: Padding(
                                          padding: const EdgeInsets.all(8),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                DateFormat('dd MMM yyyy | hh:mm a')
                                                    .format(tx.createdAt),
                                                style: const TextStyle(fontSize: 11.5),
                                              ),
                                              if (tx.note.isNotEmpty)
                                                Text(
                                                  'নোট: ${tx.note}',
                                                  style: TextStyle(
                                                      fontSize: 11, color: Colors.grey.shade700),
                                                ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Container(
                                          color: const Color(0xFFECFDF5),
                                          alignment: Alignment.center,
                                          padding: const EdgeInsets.symmetric(vertical: 10),
                                          child: Text(
                                            !isGive ? '${tx.amount.toStringAsFixed(0)} ৳' : '',
                                            style: const TextStyle(
                                              color: AppTheme.receiveGreen,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Container(
                                          color: const Color(0xFFFEF2F2),
                                          alignment: Alignment.center,
                                          padding: const EdgeInsets.symmetric(vertical: 10),
                                          child: Text(
                                            isGive ? '${tx.amount.toStringAsFixed(0)} ৳' : '',
                                            style: const TextStyle(
                                              color: AppTheme.giveRed,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Padding(
                                          padding: const EdgeInsets.only(right: 8),
                                          child: Text(
                                            '${run.abs().toStringAsFixed(0)} ৳',
                                            textAlign: TextAlign.end,
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: run > 0
                                                  ? AppTheme.giveRed
                                                  : run < 0
                                                      ? AppTheme.receiveGreen
                                                      : Colors.black87,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),

                  // TOTAL SUMMARY ROW + BOTTOM দিচ্ছি / নিচ্ছি BUTTONS
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      border: Border(top: BorderSide(color: Colors.grey.shade200)),
                    ),
                    child: Row(
                      children: [
                        const Expanded(
                          flex: 3,
                          child: Text('মোট',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            '${sumGot.toStringAsFixed(0)} ৳',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.receiveGreen,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            '${sumGave.toStringAsFixed(0)} ৳',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.giveRed,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            '${(sumGave - sumGot).abs().toStringAsFixed(0)} ৳',
                            textAlign: TextAlign.end,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppTheme.giveRed,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: () => _openQuickEntrySheet(party, isGive: true),
                              child: const Text(
                                'দিচ্ছি',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppTheme.receiveGreen,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: () => _openQuickEntrySheet(party, isGive: false),
                              child: const Text(
                                'নিচ্ছি',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
