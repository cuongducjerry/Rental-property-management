import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/cashflow_provider.dart';
import 'providers/contract_provider.dart';
import 'providers/house_rule_provider.dart';
import 'providers/invoice_provider.dart';
import 'providers/issue_provider.dart';
import 'providers/maintenance_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/room_provider.dart';
import 'providers/settings_provider.dart';
import 'screens/admin/admin_dashboard_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/landlord/landlord_onboarding_screen.dart';
import 'screens/landlord/landlord_shell.dart';
import 'screens/tenant/join_room_screen.dart';
import 'screens/tenant/tenant_shell.dart';
import 'services/auth_service.dart';
import 'services/firestore_service.dart';
import 'widgets/app_svg_icon.dart';

class SmartTroApp extends StatelessWidget {
  final AuthService authService;
  final FirestoreService firestoreService;
  final SettingsProvider settings;

  const SmartTroApp({
    super.key,
    required this.authService,
    required this.firestoreService,
    required this.settings,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<FirestoreService>.value(value: firestoreService),
        ChangeNotifierProvider<SettingsProvider>.value(value: settings),
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(authService),
        ),
        ChangeNotifierProxyProvider<AuthProvider, RoomProvider>(
          create: (_) => RoomProvider(firestoreService),
          update: (_, auth, provider) => provider!..bindUser(auth.user),
        ),
        ChangeNotifierProxyProvider<AuthProvider, InvoiceProvider>(
          create: (_) => InvoiceProvider(firestoreService),
          update: (_, auth, provider) => provider!..bindUser(auth.user),
        ),
        ChangeNotifierProxyProvider<AuthProvider, IssueProvider>(
          create: (_) => IssueProvider(firestoreService),
          update: (_, auth, provider) => provider!..bindUser(auth.user),
        ),
        ChangeNotifierProxyProvider<AuthProvider, ContractProvider>(
          create: (_) => ContractProvider(firestoreService),
          update: (_, auth, provider) => provider!..bindUser(auth.user),
        ),
        ChangeNotifierProxyProvider<AuthProvider, NotificationProvider>(
          create: (_) => NotificationProvider(firestoreService),
          update: (_, auth, provider) => provider!..bindUser(auth.user),
        ),
        ChangeNotifierProxyProvider<AuthProvider, CashflowProvider>(
          create: (_) => CashflowProvider(firestoreService),
          update: (_, auth, provider) => provider!..bindUser(auth.user),
        ),
        ChangeNotifierProxyProvider<AuthProvider, HouseRuleProvider>(
          create: (_) => HouseRuleProvider(firestoreService),
          update: (_, auth, provider) => provider!..bindUser(auth.user),
        ),
        ChangeNotifierProxyProvider<AuthProvider, MaintenanceProvider>(
          create: (_) => MaintenanceProvider(firestoreService),
          update: (_, auth, provider) => provider!..bindUser(auth.user),
        ),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, s, _) => MaterialApp(
          title: 'SmartTro',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: s.darkMode ? ThemeMode.dark : ThemeMode.light,
          home: const AuthGate(),
        ),
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (auth.isInitializing) return const _SplashScreen();
    if (!auth.isLoggedIn) return const LoginScreen();

    final user = auth.user;
    if (user == null) {
      return _SplashScreen(onSignOut: auth.signOut);
    }
    if (user.isAdmin) return const AdminDashboardScreen();
    if (user.isLandlord) {
      final rooms = context.watch<RoomProvider>();
      if (user.needsOnboarding && !rooms.isLoading && rooms.totalRooms == 0) {
        return const LandlordOnboardingScreen();
      }
      return const LandlordShell();
    }
    if (!user.hasRoom) return const JoinRoomScreen();
    return const TenantShell();
  }
}

class _SplashScreen extends StatelessWidget {
  final VoidCallback? onSignOut;

  const _SplashScreen({this.onSignOut});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [scheme.primary, scheme.secondary],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: scheme.primary.withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const AppSvgIcon(
                AppIcon.home,
                size: 48,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'SmartTro',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
            ),
            const SizedBox(height: 24),
            const CircularProgressIndicator(),
            if (onSignOut != null) ...[
              const SizedBox(height: 24),
              TextButton(onPressed: onSignOut, child: const Text('Đăng xuất')),
            ],
          ],
        ),
      ),
    );
  }
}
