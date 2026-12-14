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

class CustomerDetailScreen extends StatefulWidget {
  final String uid;
  final CustomerModel customer;

  const CustomerDetailScreen({
    super.key,
    required this.uid,
    required this.customer,
  });

  @override
  State<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends State<CustomerDetailScreen> {
  final _giveCtrl = TextEditingController();
  final _getCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  DateTime _selectedDate = DateTime.now();
  bool _sendSms = false;
  bool _hasPhotoNote = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _giveCtrl.addListener(() {
      if (_giveCtrl.text.isNotEmpty && _getCtrl.text.isNotEmpty) {
        _getCtrl.clear();
      }
      setState(() {});
    });
    _getCtrl.addListener(() {
      if (_getCtrl.text.isNotEmpty && _giveCtrl.text.isNotEmpty) {
        _giveCtrl.clear();
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _giveCtrl.dispose();
    _getCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.take(2).toString();
    return '${parts[0].characters.first}${parts[1].characters.first}';
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'এইমাত্র';
    if (diff.inHours < 1) return '${diff.inMinutes} মিনিট আগে';
    if (diff.inDays < 1) return '${diff.inHours} ঘণ্টা আগে';
    return '${diff.inDays} দিন আগে';
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _callPhone(String phone) async {
    if (phone.trim().isEmpty) return;
    final uri = Uri(scheme: 'tel', path: phone.trim());
    await launchUrl(uri);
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

  Future<void> _submitTransaction(CustomerModel party, UserModel? user) async {
    final giveAmt = double.tryParse(_giveCtrl.text.trim()) ?? 0;
    final getAmt = double.tryParse(_getCtrl.text.trim()) ?? 0;
    final isGive = giveAmt > 0;
    final amount = isGive ? giveAmt : getAmt;
    if (amount <= 0 || _saving) return;

    setState(() => _saving = true);
    try {
      final shop = context.read<ShopFirestoreService>();
      final noteText = _hasPhotoNote && _noteCtrl.text.trim().isEmpty
          ? 'রসিদ সংযুক্ত'
          : _noteCtrl.text.trim();

      await shop.addLedgerTransaction(
        uid: widget.uid,
        customer: party,
        isGive: isGive,
        amount: amount,
        note: noteText,
        deductSmsCredit: _sendSms && (user?.smsCredits ?? 0) > 0,
        date: _selectedDate,
      );

      if (_sendSms && party.phone.trim().isNotEmpty) {
        final msg = TagadaService.buildMessage(
          shopName: user?.shopName ?? 'CashBox',
          customerName: party.name,
          dueAmount: isGive ? party.balance + amount : party.balance - amount,
          isBangla: context.read<LocaleProvider>().isBangla,
        );
        await TagadaService.sendSms(phone: party.phone, message: msg);
      }

      _giveCtrl.clear();
      _getCtrl.clear();
      _noteCtrl.clear();
      setState(() {
        _sendSms = false;
        _hasPhotoNote = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('হিসাব সফলভাবে সংরক্ষণ হয়েছে!'),
            backgroundColor: AppTheme.primary,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _openReportSheet(
    CustomerModel party,
    List<TransactionModel> txs,
    UserModel? user,
  ) {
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
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${party.name} — রিপোর্ট',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'মোট লেনদেন: ${txs.length}টি',
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => PdfReportService.shareCustomerStatement(
                      shopName: shopName,
                      shopPhone: user?.phone ?? '',
                      customer: party,
                      transactions: txs,
                    ),
                    icon: const Icon(Icons.picture_as_pdf, size: 18),
                    label: const Text('PDF'),
                  ),
                ],
              ),
            ),
            if (party.phone.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => TagadaService.sendSms(phone: party.phone, message: msg),
                        icon: const Icon(Icons.sms_outlined, size: 18),
                        label: const Text('SMS তাগাদা'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            TagadaService.sendWhatsApp(phone: party.phone, message: msg),
                        icon: const Icon(Icons.chat, color: Colors.green, size: 18),
                        label: const Text('WhatsApp'),
                      ),
                    ),
                  ],
                ),
              ),
            const Divider(height: 1),
            Expanded(
              child: txs.isEmpty
                  ? const Center(child: Text('এখনো কোনো লেনদেন নেই'))
                  : ListView.separated(
                      controller: scrollCtrl,
                      padding: const EdgeInsets.all(16),
                      itemCount: txs.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final tx = txs[i];
                        final isGive = tx.category == 'due_give';
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            tx.note.isEmpty ? (isGive ? 'দিলাম (বাকি)' : 'পেলাম (জমা)') : tx.note,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(DateFormat('dd MMM yyyy, hh:mm a').format(tx.createdAt)),
                          trailing: Text(
                            '${isGive ? 'দিলাম' : 'পেলাম'} ৳${tx.amount.toStringAsFixed(0)}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: isGive ? AppTheme.giveRed : AppTheme.receiveGreen,
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shop = context.read<ShopFirestoreService>();
    final user = context.watch<UserModel?>();

    final giveAmt = double.tryParse(_giveCtrl.text.trim()) ?? 0;
    final getAmt = double.tryParse(_getCtrl.text.trim()) ?? 0;
    final canSubmit = (giveAmt > 0 || getAmt > 0) && !_saving;

    return StreamBuilder<CustomerModel?>(
      stream: shop.watchSingleCustomer(widget.uid, widget.customer.id),
      initialData: widget.customer,
      builder: (context, custSnap) {
        final party = custSnap.data ?? widget.customer;
        final isRec = party.balance > 0;
        final isPay = party.balance < 0;
        final balanceLabel = isRec
            ? 'পাবো ৳ ${party.balance.toStringAsFixed(2)}'
            : isPay
                ? 'দেবো ৳ ${party.balance.abs().toStringAsFixed(2)}'
                : 'পরিশোধিত ৳ 0.00';
        final balanceColor = isRec
            ? AppTheme.giveRed
            : isPay
                ? AppTheme.receiveGreen
                : AppTheme.primary;

        return StreamBuilder<List<TransactionModel>>(
          stream: shop.watchCustomerTransactions(widget.uid, party.id),
          builder: (context, txSnap) {
            final txs = txSnap.data ?? [];

            return Scaffold(
              backgroundColor: Colors.white,
              appBar: AppBar(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF0F172A),
                elevation: 0,
                titleSpacing: 0,
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(1),
                  child: Container(height: 1, color: Colors.grey.shade200),
                ),
                title: Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: AppTheme.primary,
                      child: Text(
                        _initials(party.name),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            party.name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          if (party.phone.isNotEmpty)
                            GestureDetector(
                              onTap: () => _callPhone(party.phone),
                              child: Row(
                                children: [
                                  Icon(Icons.phone, size: 13, color: Colors.grey.shade600),
                                  const SizedBox(width: 4),
                                  Text(
                                    party.phone,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                actions: [
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert),
                    onSelected: (val) async {
                      if (val == 'edit') {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AddPartyScreen(uid: widget.uid, existing: party),
                          ),
                        );
                      } else if (val == 'delete') {
                        await _confirmDelete(party);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit_outlined, size: 20),
                            SizedBox(width: 12),
                            Text('এডিট', style: TextStyle(fontSize: 15)),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete_outline, size: 20, color: AppTheme.giveRed),
                            SizedBox(width: 12),
                            Text('ডিলিট',
                                style: TextStyle(fontSize: 15, color: AppTheme.giveRed)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              body: Column(
                children: [
                  // LIVE BALANCE + REPORT STRIP
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                balanceLabel,
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: balanceColor,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '(${_timeAgo(party.updatedAt)})',
                                style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
                              ),
                            ],
                          ),
                        ),
                        InkWell(
                          onTap: () => _openReportSheet(party, txs, user),
                          borderRadius: BorderRadius.circular(24),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.receipt_long_outlined,
                                    size: 18, color: Color(0xFF0F172A)),
                                SizedBox(width: 6),
                                Text(
                                  'রিপোর্ট',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // DIRECT ENTRY FORM + RECENT LEDGER LIST
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        // Side-by-side Give / Get Boxes
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _giveCtrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(decimal: true),
                                decoration: InputDecoration(
                                  prefixText: '৳ ',
                                  prefixStyle: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                    color: Color(0xFF0F172A),
                                  ),
                                  hintText: party.type == 'supplier' ? 'দিলাম' : 'দিলাম/বেচা',
                                  filled: true,
                                  fillColor: Colors.white,
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide(color: Colors.grey.shade400),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide:
                                        const BorderSide(color: AppTheme.giveRed, width: 1.6),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: _getCtrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(decimal: true),
                                decoration: InputDecoration(
                                  prefixText: '৳ ',
                                  prefixStyle: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                    color: Color(0xFF0F172A),
                                  ),
                                  hintText: party.type == 'supplier' ? 'পেলাম/কেনা' : 'পেলাম',
                                  filled: true,
                                  fillColor: Colors.white,
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide(color: Colors.grey.shade400),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: const BorderSide(
                                        color: AppTheme.receiveGreen, width: 1.6),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Note Box
                        TextField(
                          controller: _noteCtrl,
                          decoration: InputDecoration(
                            hintText: 'বিবরণ',
                            prefixIcon: const Icon(Icons.edit_note_rounded),
                            filled: true,
                            fillColor: Colors.white,
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(color: Colors.grey.shade400),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: AppTheme.primary, width: 1.5),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Date + Cash-Message Toggle + Photo Row
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            InkWell(
                              onTap: _pickDate,
                              borderRadius: BorderRadius.circular(24),
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.calendar_today_outlined, size: 16),
                                    const SizedBox(width: 6),
                                    Text(
                                      DateFormat('dd MMM').format(_selectedDate),
                                      style: const TextStyle(fontWeight: FontWeight.w500),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.only(left: 12, right: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(24),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text('ক্যাশ-মেসেজ',
                                      style: TextStyle(fontWeight: FontWeight.w500)),
                                  Switch(
                                    value: _sendSms,
                                    activeThumbColor: AppTheme.primary,
                                    onChanged: (v) => setState(() => _sendSms = v),
                                  ),
                                ],
                              ),
                            ),
                            InkWell(
                              onTap: () {
                                setState(() => _hasPhotoNote = !_hasPhotoNote);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(_hasPhotoNote
                                        ? 'রসিদ ট্যাগ যুক্ত করা হয়েছে'
                                        : 'রসিদ ট্যাগ সরানো হয়েছে'),
                                    duration: const Duration(seconds: 1),
                                  ),
                                );
                              },
                              borderRadius: BorderRadius.circular(24),
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                                decoration: BoxDecoration(
                                  color: _hasPhotoNote
                                      ? AppTheme.primary.withValues(alpha: 0.14)
                                      : const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.add_a_photo_outlined,
                                      size: 16,
                                      color: _hasPhotoNote ? AppTheme.primary : Colors.black87,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'ছবি',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w500,
                                        color: _hasPhotoNote ? AppTheme.primary : Colors.black87,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),

                        // SMS Remaining Info Card
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0FDFA),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppTheme.primary.withValues(alpha: 0.45),
                              width: 1.2,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.info, color: AppTheme.primary, size: 24),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'ক্যাশ-মেসেজ অবশিষ্ট: ${user?.smsCredits ?? 10}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                        color: Color(0xFF0F172A),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    const Text(
                                      'ক্যাশ-মেসেজের মাধ্যমে ক্যাশবক্স থেকে লেনদেনের মেসেজ পাঠানো যায়।',
                                      style: TextStyle(fontSize: 13, color: Color(0xFF334155)),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        // RECENT TRANSACTIONS FOR THIS PARTY
                        if (txs.isNotEmpty) ...[
                          const SizedBox(height: 22),
                          const Text(
                            'সাম্প্রতিক লেনদেন',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          const SizedBox(height: 8),
                          ...txs.take(6).map((tx) {
                            final isGive = tx.category == 'due_give';
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: Colors.grey.shade200),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          tx.note.isEmpty
                                              ? (isGive ? 'দিলাম' : 'পেলাম')
                                              : tx.note,
                                          style: const TextStyle(fontWeight: FontWeight.w600),
                                        ),
                                        Text(
                                          DateFormat('dd MMM yyyy, hh:mm a').format(tx.createdAt),
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '${isGive ? 'দিলাম' : 'পেলাম'} ৳${tx.amount.toStringAsFixed(0)}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: isGive ? AppTheme.giveRed : AppTheme.receiveGreen,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ],
                    ),
                  ),

                  // BOTTOM CONFIRM BUTTON
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                      child: SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton(
                          onPressed: canSubmit ? () => _submitTransaction(party, user) : null,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.primary,
                            disabledBackgroundColor: AppTheme.primary.withValues(alpha: 0.25),
                            foregroundColor: Colors.white,
                            disabledForegroundColor: Colors.white,
                            shape: const StadiumBorder(),
                          ),
                          child: _saving
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                      color: Colors.white, strokeWidth: 2),
                                )
                              : const Text(
                                  'নিশ্চিত',
                                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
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
      },
    );
  }
}
