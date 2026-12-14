import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../models/app_config_model.dart';
import '../../models/customer_model.dart';
import '../../models/user_model.dart';
import '../../services/shop_firestore_service.dart';
import '../../widgets/banner_ad_slider.dart';
import '../cashbox/expense_book_screen.dart';
import '../ledger/add_party_screen.dart';
import '../ledger/due_book_screen.dart';
import '../ledger/customer_detail_screen.dart';
import '../notes/business_notes_screen.dart';
import '../stock/stock_tab.dart';
import '../subscription/subscription_screen.dart';
import '../support/support_chat_screen.dart';
import '../tools/group_tagada_screen.dart';

class DashboardTab extends StatefulWidget {
  final UserModel user;
  final void Function(int tabIndex) onNavigate;

  const DashboardTab({
    super.key,
    required this.user,
    required this.onNavigate,
  });

  @override
  State<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<DashboardTab> {
  String _query = '';
  String _filter = 'all'; // 'all' | 'receivable' | 'payable' | 'customer' | 'supplier'

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.characters.take(2).toString();
    }
    return '${parts[0].characters.first}${parts[1].characters.first}';
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'এইমাত্র';
    if (diff.inHours < 1) return '${diff.inMinutes} মিনিট';
    if (diff.inDays < 1) return '${diff.inHours} ঘণ্টা';
    return '${diff.inDays} দিন';
  }

  void _openShopSwitcher() {
    final shopService = context.read<ShopFirestoreService>();
    final shops = widget.user.shops.isEmpty
        ? [widget.user.shopName.isEmpty ? 'আমার ব্যবসা' : widget.user.shopName]
        : widget.user.shops;
    final newShopCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'মাল্টি ব্যবসা সুইচ করুন',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ...shops.map(
              (s) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: AppTheme.primary.withValues(alpha: 0.12),
                  child: const Icon(Icons.storefront, color: AppTheme.primary),
                ),
                title: Text(s, style: const TextStyle(fontWeight: FontWeight.w600)),
                trailing: s == widget.user.shopName
                    ? const Icon(Icons.check_circle, color: AppTheme.primary)
                    : null,
                onTap: () async {
                  await shopService.switchBusiness(widget.user.uid, s);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              ),
            ),
            const Divider(height: 24),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: newShopCtrl,
                    decoration: const InputDecoration(
                      hintText: 'নতুন ব্যবসার নাম লিখুন',
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () async {
                    if (newShopCtrl.text.trim().isEmpty) return;
                    await shopService.addBusiness(widget.user.uid, newShopCtrl.text);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('যোগ করুন'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _openInboxSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SizedBox(
        height: 380,
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'ইনবক্স নোটিশ',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('notices')
                    .orderBy('createdAt', descending: true)
                    .limit(15)
                    .snapshots(),
                builder: (context, snap) {
                  final docs = snap.data?.docs ?? [];
                  if (docs.isEmpty) {
                    return const Center(child: Text('এখনো কোনো নোটিশ নেই'));
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: docs.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final d = docs[i].data();
                      return ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFFCCFBF1),
                          child: Icon(Icons.campaign_rounded, color: AppTheme.primary),
                        ),
                        title: Text(
                          d['title'] ?? 'নোটিশ',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(d['body'] ?? ''),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openQrDialog(AppConfigModel config) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('দোকানের QR কোড'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDFA),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.primary.withValues(alpha: 0.3)),
              ),
              child: const Icon(Icons.qr_code_2_rounded, size: 120, color: AppTheme.primary),
            ),
            const SizedBox(height: 12),
            Text(
              widget.user.shopName.isEmpty ? 'ক্যাশবক্স' : widget.user.shopName,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            if (widget.user.phone.isNotEmpty) Text(widget.user.phone),
            if (config.bkashNumber.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('বিকাশ/নগদ: ${config.bkashNumber}',
                  style: const TextStyle(fontSize: 12, color: Colors.black54)),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('ঠিক আছে'),
          ),
        ],
      ),
    );
  }

  void _openSmsCreditDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ক্যাশবক্স-মেসেজ (SMS)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.sms_outlined, size: 48, color: AppTheme.primary),
            const SizedBox(height: 10),
            Text(
              'আপনার বাকি SMS কোটা: ${widget.user.smsCredits}টি',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 6),
            const Text(
              'প্রো প্ল্যানে আপগ্রেড করলে আরও বেশি ফ্রি SMS তাগাদা পাবেন।',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.black54),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('বন্ধ করুন'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => SubscriptionScreen(user: widget.user)),
              );
            },
            child: const Text('প্রো প্ল্যান দেখুন'),
          ),
        ],
      ),
    );
  }

  Future<void> _runBackup() async {
    await context.read<ShopFirestoreService>().markBackupNow(widget.user.uid);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('ডাটা ক্লাউডে নিরাপদে ব্যাকআপ হয়েছে!'),
        backgroundColor: AppTheme.primary,
      ),
    );
  }

  void _showFilterSheet() {
    final options = <String, String>{
      'all': 'সব দেখুন',
      'receivable': 'শুধু পাবো (বাকি)',
      'payable': 'শুধু দেবো',
      'customer': 'শুধু কাস্টমার',
      'supplier': 'শুধু সাপ্লায়ার',
    };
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
            const Text('ফিল্টার করুন', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ...options.entries.map(
              (e) => ListTile(
                title: Text(e.value),
                trailing: _filter == e.key
                    ? const Icon(Icons.check_circle, color: AppTheme.primary)
                    : null,
                onTap: () {
                  setState(() => _filter = e.key);
                  Navigator.pop(ctx);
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
    final l10n = context.watch<LocaleProvider>();
    final config = context.watch<AppConfigModel>();
    final shop = context.read<ShopFirestoreService>();

    final shopName = widget.user.shopName.isEmpty ? l10n.t('app_name') : widget.user.shopName;
    final planLabel = widget.user.plan == 'trial'
        ? 'গোল্ড (ট্রায়াল)'
        : widget.user.isProActive
            ? 'গোল্ড (প্রো)'
            : 'ফ্রি প্ল্যান';

    final avatarPalette = [
      const Color(0xFFDCFCE7),
      const Color(0xFFFEF3C7),
      const Color(0xFFCCFBF1),
      const Color(0xFFE0E7FF),
      const Color(0xFFFCE7F3),
    ];

    return Scaffold(
      backgroundColor: AppTheme.primary,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => AddPartyScreen(uid: widget.user.uid)),
        ),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: const StadiumBorder(),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text(
          'নতুন কাস্টমার/সাপ্লায়ার',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: StreamBuilder<List<CustomerModel>>(
          stream: shop.watchCustomers(widget.user.uid),
          builder: (context, snap) {
            final allParties = snap.data ?? [];
            double totalReceivable = 0;
            double totalPayable = 0;
            int custCount = 0;
            int suppCount = 0;

            for (final c in allParties) {
              if (c.type == 'supplier') {
                suppCount++;
              } else {
                custCount++;
              }
              if (c.balance > 0) totalReceivable += c.balance;
              if (c.balance < 0) totalPayable += c.balance.abs();
            }

            var visibleList = allParties;
            if (_query.isNotEmpty) {
              visibleList = visibleList
                  .where((c) =>
                      c.name.toLowerCase().contains(_query) ||
                      c.phone.contains(_query))
                  .toList();
            }
            if (_filter == 'receivable') {
              visibleList = visibleList.where((c) => c.balance > 0).toList();
            } else if (_filter == 'payable') {
              visibleList = visibleList.where((c) => c.balance < 0).toList();
            } else if (_filter == 'customer') {
              visibleList = visibleList.where((c) => c.type != 'supplier').toList();
            } else if (_filter == 'supplier') {
              visibleList = visibleList.where((c) => c.type == 'supplier').toList();
            }

            return Column(
              children: [
                // 1. TOP TEAL + GOLD HEADER
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppTheme.primary, AppTheme.primaryDark],
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            InkWell(
                              onTap: _openShopSwitcher,
                              borderRadius: BorderRadius.circular(24),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.workspace_premium,
                                        color: AppTheme.accent, size: 20),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        shopName,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Color(0xFF0F172A),
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    const Icon(Icons.keyboard_arrow_down_rounded,
                                        color: Color(0xFF0F172A), size: 20),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            GestureDetector(
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => SubscriptionScreen(user: widget.user),
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.only(left: 6),
                                child: Text(
                                  planLabel,
                                  style: const TextStyle(
                                    color: Color(0xFFFDE68A),
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: FirebaseFirestore.instance
                            .collection('notices')
                            .limit(20)
                            .snapshots(),
                        builder: (context, nSnap) {
                          final count = nSnap.data?.docs.length ?? 0;
                          return Stack(
                            clipBehavior: Clip.none,
                            children: [
                              _HeaderAction(
                                icon: Icons.mark_email_unread_outlined,
                                label: 'ইনবক্স',
                                onTap: _openInboxSheet,
                              ),
                              if (count > 0)
                                Positioned(
                                  right: -4,
                                  top: -4,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: AppTheme.accent,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      '$count',
                                      style: const TextStyle(
                                        color: Color(0xFF0F172A),
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(width: 14),
                      _HeaderAction(
                        icon: Icons.support_agent_rounded,
                        label: 'সাপোর্ট',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SupportChatScreen(user: widget.user),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // 2. MAIN CURVED CONTENT AREA
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      color: Color(0xFFF6FBF9),
                      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                    ),
                    child: RefreshIndicator(
                      color: AppTheme.primary,
                      onRefresh: () async {
                        await shop.refreshFromServer(widget.user.uid);
                        if (mounted) setState(() {});
                      },
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.only(bottom: 92),
                      children: [
                        // 8-ICON QUICK FEATURE GRID
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
                          child: GridView.count(
                            crossAxisCount: 4,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 6,
                            childAspectRatio: 0.92,
                            children: [
                              _QuickToolItem(
                                icon: Icons.menu_book_rounded,
                                color: const Color(0xFF0F766E),
                                label: 'বাকির খাতা',
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => DueBookScreen(user: widget.user),
                                  ),
                                ),
                              ),
                              _QuickToolItem(
                                icon: Icons.receipt_long_outlined,
                                color: const Color(0xFFE11D48),
                                label: 'খরচের খাতা',
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ExpenseBookScreen(uid: widget.user.uid),
                                  ),
                                ),
                              ),
                              _QuickToolItem(
                                icon: Icons.inventory_2_outlined,
                                color: const Color(0xFFDC2626),
                                label: 'স্টক হিসাব',
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => Scaffold(
                                      appBar: AppBar(title: const Text('স্টক হিসাব')),
                                      body: StockTab(uid: widget.user.uid),
                                    ),
                                  ),
                                ),
                              ),
                              _QuickToolItem(
                                icon: Icons.sticky_note_2_outlined,
                                color: const Color(0xFFF59E0B),
                                label: 'ব্যবসার নোট',
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => BusinessNotesScreen(uid: widget.user.uid),
                                  ),
                                ),
                              ),
                              _QuickToolItem(
                                icon: Icons.notifications_active_outlined,
                                color: const Color(0xFF16A34A),
                                label: 'গ্রুপ তাগাদা',
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => GroupTagadaScreen(
                                      uid: widget.user.uid,
                                      shopName: shopName,
                                    ),
                                  ),
                                ),
                              ),
                              _QuickToolItem(
                                icon: Icons.cloud_upload_outlined,
                                color: const Color(0xFF16A34A),
                                label: 'ডাটা ব্যাকআপ',
                                onTap: _runBackup,
                              ),
                              _QuickToolItem(
                                icon: Icons.point_of_sale_outlined,
                                color: const Color(0xFFF59E0B),
                                label: 'ক্যাশবক্স',
                                onTap: () => widget.onNavigate(1),
                              ),
                            ],
                          ),
                        ),

                        // ADMIN BANNER AD SLIDER (TOP POSITION)
                        if (config.enableBannerAds && config.bannerPosition != 'bottom')
                          const Padding(
                            padding: EdgeInsets.fromLTRB(14, 0, 14, 10),
                            child: BannerAdSlider(),
                          ),

                        // WHITE CURVED LEDGER CARD SECTION
                        Container(
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                            boxShadow: [
                              BoxShadow(
                                color: Color(0x0D000000),
                                blurRadius: 10,
                                offset: Offset(0, -2),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
                          child: Column(
                            children: [
                              // TOTAL RECEIVABLE / PAYABLE SUMMARY
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      children: [
                                        Text(
                                          totalReceivable.toStringAsFixed(0),
                                          style: const TextStyle(
                                            fontSize: 26,
                                            fontWeight: FontWeight.bold,
                                            color: AppTheme.giveRed,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        const Text(
                                          'মোট পাবো',
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: Color(0xFF334155),
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    width: 1,
                                    height: 44,
                                    color: Colors.grey.shade200,
                                  ),
                                  Expanded(
                                    child: Column(
                                      children: [
                                        Text(
                                          totalPayable.toStringAsFixed(0),
                                          style: const TextStyle(
                                            fontSize: 26,
                                            fontWeight: FontWeight.bold,
                                            color: AppTheme.receiveGreen,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        const Text(
                                          'মোট দেবো',
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: Color(0xFF334155),
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),

                              // SEARCH BAR + FILTER + LANGUAGE BUTTONS
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      onChanged: (v) => setState(() => _query = v.toLowerCase()),
                                      decoration: InputDecoration(
                                        hintText: 'খোঁজ',
                                        prefixIcon: const Icon(Icons.search, color: Colors.black54),
                                        filled: true,
                                        fillColor: const Color(0xFFF1F5F9),
                                        contentPadding: const EdgeInsets.symmetric(vertical: 10),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(26),
                                          borderSide: BorderSide.none,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  _CircleIconBtn(
                                    icon: Icons.tune_rounded,
                                    active: _filter != 'all',
                                    onTap: _showFilterSheet,
                                  ),
                                  const SizedBox(width: 8),
                                  _CircleIconBtn(
                                    icon: Icons.translate_rounded,
                                    onTap: l10n.toggleLanguage,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),

                              // COUNT HEADER ROW
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'কাস্টমার $custCount / সাপ্লায়ার $suppCount',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF334155),
                                    ),
                                  ),
                                  RichText(
                                    text: const TextSpan(
                                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                                      children: [
                                        TextSpan(
                                          text: 'পাবো',
                                          style: TextStyle(color: AppTheme.giveRed),
                                        ),
                                        TextSpan(
                                          text: ' / ',
                                          style: TextStyle(color: Colors.black45),
                                        ),
                                        TextSpan(
                                          text: 'দেবো',
                                          style: TextStyle(color: AppTheme.receiveGreen),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),

                              // CUSTOMER & SUPPLIER LIST
                              if (visibleList.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 32),
                                  child: Column(
                                    children: [
                                      Icon(Icons.people_outline_rounded,
                                          size: 46, color: Colors.grey.shade400),
                                      const SizedBox(height: 8),
                                      Text(
                                        'কোনো কাস্টমার বা সাপ্লায়ার নেই\nনিচের "+ নতুন কাস্টমার/সাপ্লায়ার" বাটনে যোগ করুন',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                ListView.separated(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: visibleList.length,
                                  separatorBuilder: (_, __) => Divider(
                                    height: 1,
                                    color: Colors.grey.shade100,
                                  ),
                                  itemBuilder: (_, i) {
                                    final c = visibleList[i];
                                    final isRec = c.balance > 0;
                                    final isPay = c.balance < 0;
                                    final amountColor = isRec
                                        ? AppTheme.giveRed
                                        : isPay
                                            ? AppTheme.receiveGreen
                                            : Colors.black54;
                                    final bgColor = avatarPalette[i % avatarPalette.length];

                                    return ListTile(
                                      contentPadding: const EdgeInsets.symmetric(vertical: 4),
                                      onTap: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => CustomerDetailScreen(
                                            uid: widget.user.uid,
                                            customer: c,
                                          ),
                                        ),
                                      ),
                                      leading: CircleAvatar(
                                        radius: 22,
                                        backgroundColor: bgColor,
                                        backgroundImage: c.photoBase64 != null
                                            ? MemoryImage(base64Decode(c.photoBase64!))
                                            : null,
                                        child: c.photoBase64 == null
                                            ? Text(
                                                _initials(c.name),
                                                style: const TextStyle(
                                                  color: Color(0xFF0F172A),
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 14,
                                                ),
                                              )
                                            : null,
                                      ),
                                      title: Text(
                                        c.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 15,
                                        ),
                                      ),
                                      subtitle: Text(
                                        '${c.type == 'supplier' ? 'সাপ্লায়ার | ' : ''}${_timeAgo(c.updatedAt)}',
                                        style: TextStyle(
                                          color: Colors.grey.shade600,
                                          fontSize: 12,
                                        ),
                                      ),
                                      trailing: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            c.balance.abs().toStringAsFixed(2),
                                            style: TextStyle(
                                              color: amountColor,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16,
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          const Icon(Icons.chevron_right_rounded,
                                              color: Colors.black45, size: 20),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                            ],
                          ),
                        ),

                        // ADMIN BANNER AD SLIDER (BOTTOM POSITION)
                        if (config.enableBannerAds && config.bannerPosition == 'bottom')
                          const Padding(
                            padding: EdgeInsets.fromLTRB(14, 12, 14, 4),
                            child: BannerAdSlider(),
                          ),
                      ],
                    ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _HeaderAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _HeaderAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 22),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickToolItem extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  const _QuickToolItem({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 25),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1E293B),
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }
}

class _CircleIconBtn extends StatelessWidget {
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  const _CircleIconBtn({
    required this.icon,
    this.active = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: active ? AppTheme.primary.withValues(alpha: 0.14) : const Color(0xFFF1F5F9),
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: active ? AppTheme.primary : const Color(0xFF334155),
          size: 20,
        ),
      ),
    );
  }
}
