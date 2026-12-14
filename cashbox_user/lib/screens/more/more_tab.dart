import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../models/app_config_model.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/pdf_report_service.dart';
import '../../services/shop_firestore_service.dart';
import '../subscription/subscription_screen.dart';

class MoreTab extends StatelessWidget {
  final UserModel user;
  const MoreTab({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final l10n = context.watch<LocaleProvider>();
    final config = context.watch<AppConfigModel>();
    final shop = context.read<ShopFirestoreService>();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: AppTheme.primary,
              child: Icon(Icons.store, color: Colors.white),
            ),
            title: Text(user.shopName,
                style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('${user.name} • ${user.phone}'),
            trailing: Chip(
              label: Text(user.isProActive
                  ? l10n.t('pro_plan')
                  : l10n.t('free_plan')),
              backgroundColor: user.isProActive
                  ? AppTheme.accent.withValues(alpha: 0.25)
                  : Colors.grey.shade200,
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (config.enableSubscriptions)
          Card(
            child: ListTile(
              leading: const Icon(Icons.workspace_premium, color: AppTheme.accent),
              title: Text(l10n.t('subscription')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => SubscriptionScreen(user: user)),
              ),
            ),
          ),
        if (config.enablePdfReport)
          Card(
            child: ListTile(
              leading: const Icon(Icons.picture_as_pdf, color: AppTheme.giveRed),
              title: Text(l10n.t('pdf_report')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                final customers = await shop.watchCustomers(user.uid).first;
                final txs = await shop.watchRecentTransactions(user.uid).first;
                await PdfReportService.shareShopSummary(
                  shopName: user.shopName,
                  customers: customers,
                  transactions: txs,
                );
              },
            ),
          ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.translate, color: AppTheme.primary),
            title: Text(l10n.isBangla
                ? 'ভাষা পরিবর্তন (English)'
                : 'Switch Language (বাংলা)'),
            onTap: l10n.toggleLanguage,
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => context.read<AuthService>().signOut(),
          icon: const Icon(Icons.logout, color: AppTheme.giveRed),
          label: Text(l10n.t('logout'),
              style: const TextStyle(color: AppTheme.giveRed)),
        ),
      ],
    );
  }
}
