import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../cashbox/cashbox_tab.dart';
import '../more/more_tab.dart';
import '../subscription/subscription_screen.dart';
import 'dashboard_tab.dart';

class MainShell extends StatefulWidget {
  final UserModel user;
  const MainShell({super.key, required this.user});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _verifySession());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _verifySession();
    }
  }

  Future<void> _verifySession() async {
    if (!mounted) return;
    final expired = await context.read<AuthService>().checkSessionTimeout();
    if (expired && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('সেশনের মেয়াদ শেষ হয়েছে — আবার সাইন ইন করুন'),
          backgroundColor: AppTheme.giveRed,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.watch<LocaleProvider>();

    // Real-time Admin Block enforcement
    if (widget.user.isBlocked) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.t('app_name'))),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.block, size: 64, color: AppTheme.giveRed),
                const SizedBox(height: 16),
                Text(
                  l10n.t('account_blocked'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 20),
                OutlinedButton(
                  onPressed: () => context.read<AuthService>().signOut(),
                  child: Text(l10n.t('logout')),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final tabs = <Widget>[
      DashboardTab(
        user: widget.user,
        onNavigate: (i) => setState(() => _index = i),
      ),
      CashBoxTab(uid: widget.user.uid),
      SubscriptionScreen(user: widget.user),
      MoreTab(user: widget.user),
    ];

    final navItems = const <NavigationDestination>[
      NavigationDestination(
        icon: Icon(Icons.book_outlined),
        selectedIcon: Icon(Icons.book, color: AppTheme.primary),
        label: 'টালি',
      ),
      NavigationDestination(
        icon: Icon(Icons.point_of_sale_outlined),
        selectedIcon: Icon(Icons.point_of_sale, color: AppTheme.primary),
        label: 'ক্যাশবক্স',
      ),
      NavigationDestination(
        icon: Icon(Icons.account_balance_wallet_outlined),
        selectedIcon: Icon(Icons.account_balance_wallet, color: AppTheme.primary),
        label: 'প্রো প্ল্যান',
      ),
      NavigationDestination(
        icon: Icon(Icons.menu_rounded),
        selectedIcon: Icon(Icons.menu_rounded, color: AppTheme.primary),
        label: 'মেন্যু',
      ),
    ];

    final showTopBar = _index == 1 || _index == 3;

    return Scaffold(
      appBar: showTopBar
          ? AppBar(
              title: Text(_index == 1 ? 'ক্যাশবক্স' : 'মেন্যু'),
              actions: [
                TextButton(
                  onPressed: l10n.toggleLanguage,
                  child: Text(l10n.t('language'), style: const TextStyle(color: Colors.white)),
                ),
              ],
            )
          : null,
      body: tabs[_index],
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        indicatorColor: AppTheme.primary.withValues(alpha: 0.14),
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: navItems,
      ),
    );
  }
}
