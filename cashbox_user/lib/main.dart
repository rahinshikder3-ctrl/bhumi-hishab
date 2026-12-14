import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/l10n/app_strings.dart';
import 'core/theme/app_theme.dart';
import 'models/app_config_model.dart';
import 'models/user_model.dart';
import 'screens/auth/auth_screen.dart';
import 'screens/home/main_shell.dart';
import 'services/auth_service.dart';
import 'services/config_service.dart';
import 'services/shop_firestore_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  final localeProvider = LocaleProvider();
  await localeProvider.load();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: localeProvider),
        Provider(create: (_) => AuthService()),
        Provider(create: (_) => ShopFirestoreService()),
        StreamProvider<AppConfigModel>(
          create: (_) => ConfigService().watchGlobalConfig(),
          initialData: const AppConfigModel(),
        ),
      ],
      child: const CashBoxUserApp(),
    ),
  );
}

class CashBoxUserApp extends StatelessWidget {
  const CashBoxUserApp({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.watch<LocaleProvider>();
    final config = context.watch<AppConfigModel>();

    return MaterialApp(
      title: l10n.t('app_name'),
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(),
      home: config.maintenanceMode
          ? _MaintenanceScreen(l10n: l10n)
          : const _AuthGate(),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthService>();

    return StreamBuilder<User?>(
      stream: auth.authStateChanges,
      builder: (context, authSnap) {
        if (authSnap.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final fbUser = authSnap.data;
        if (fbUser == null) {
          return const AuthScreen();
        }

        return StreamBuilder<UserModel?>(
          stream: auth.watchUserProfile(fbUser.uid),
          builder: (context, profileSnap) {
            if (profileSnap.connectionState == ConnectionState.waiting) {
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }
            final user = profileSnap.data;
            if (user == null) {
              return const AuthScreen();
            }
            return MainShell(user: user);
          },
        );
      },
    );
  }
}

class _MaintenanceScreen extends StatelessWidget {
  final LocaleProvider l10n;
  const _MaintenanceScreen({required this.l10n});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.build_circle_outlined,
                  size: 64, color: AppTheme.primary),
              const SizedBox(height: 16),
              Text(l10n.t('maintenance_title'),
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text(l10n.t('maintenance_desc'), textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
