import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/admin_theme.dart';
import 'screens/admin_login_screen.dart';
import 'screens/admin_shell.dart';
import 'services/admin_auth_service.dart';
import 'services/admin_firestore_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  runApp(
    MultiProvider(
      providers: [
        Provider(create: (_) => AdminAuthService()),
        Provider(create: (_) => AdminFirestoreService()),
      ],
      child: const CashBoxAdminApp(),
    ),
  );
}

class CashBoxAdminApp extends StatelessWidget {
  const CashBoxAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CashBox Admin',
      debugShowCheckedModeBanner: false,
      theme: AdminTheme.lightTheme(),
      home: const _AdminAuthGate(),
    );
  }
}

class _AdminAuthGate extends StatelessWidget {
  const _AdminAuthGate();

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AdminAuthService>();
    return StreamBuilder<User?>(
      stream: auth.authStateChanges,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final user = snap.data;
        if (user == null) return const AdminLoginScreen();

        return FutureBuilder<bool>(
          future: auth.isUserAdmin(user.uid),
          builder: (context, adminSnap) {
            if (adminSnap.connectionState == ConnectionState.waiting) {
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }
            if (adminSnap.data != true) return const AdminLoginScreen();
            return const AdminShell();
          },
        );
      },
    );
  }
}
