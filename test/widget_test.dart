import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_tro/app.dart';
import 'package:smart_tro/core/constants.dart';
import 'package:smart_tro/models/app_user.dart';
import 'package:smart_tro/providers/auth_provider.dart';
import 'package:smart_tro/providers/settings_provider.dart';
import 'package:smart_tro/screens/auth/login_screen.dart';
import 'package:smart_tro/screens/tenant/join_room_screen.dart';
import 'package:smart_tro/services/auth_service.dart';
import 'package:smart_tro/services/invoice_calculator.dart';
import 'package:smart_tro/services/preferences_service.dart';
import 'package:smart_tro/widgets/app_svg_icon.dart';
import 'package:smart_tro/widgets/invoice_breakdown_view.dart';
import 'package:smart_tro/widgets/responsive_layout.dart';

class FakeAuthService implements AuthService {
  final _authController = StreamController<String?>.broadcast();
  final _profileController = StreamController<AppUser?>.broadcast();

  static const validEmail = 'chutro@smarttro.vn';
  static const validPassword = 'Password1';

  String? lastEmail;
  String? lastPassword;
  int signInCalls = 0;

  void emitUser(AppUser user) {
    _authController.add(user.uid);
    scheduleMicrotask(() => _profileController.add(user));
  }

  void emitSignedOut() => _authController.add(null);

  @override
  bool get isEmailVerified => true;

  @override
  Stream<String?> authStateChanges() => _authController.stream;

  @override
  Stream<AppUser?> profileStream(String uid) => _profileController.stream;

  @override
  Future<void> signIn({required String email, required String password}) async {
    signInCalls++;
    lastEmail = email;
    lastPassword = password;
    if (email != validEmail || password != validPassword) {
      throw AuthException('Email hoặc mật khẩu không đúng.');
    }
  }

  @override
  Future<void> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String role,
  }) async {}

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {}

  @override
  Future<void> sendEmailVerification() async {}

  @override
  Future<bool> reloadAndCheckEmailVerified() async => true;

  @override
  Future<void> updateProfile(String uid, Map<String, dynamic> data) async {}

  @override
  Future<void> signOut() async => emitSignedOut();

  void dispose() {
    _authController.close();
    _profileController.close();
  }
}

void main() {
  late FakeAuthService fakeAuth;
  late SettingsProvider settings;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    fakeAuth = FakeAuthService();
    settings = SettingsProvider(PreferencesService());
    await settings.load();
  });

  tearDown(() => fakeAuth.dispose());

  void usePhoneScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
  }

  Widget buildLogin() {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsProvider>.value(value: settings),
        ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider(fakeAuth)),
      ],
      child: const MaterialApp(home: LoginScreen()),
    );
  }

  group('LoginScreen', () {
    testWidgets('hien loi validate khi bo trong email va mat khau', (tester) async {
      usePhoneScreen(tester);
      await tester.pumpWidget(buildLogin());

      await tester.tap(find.byKey(const Key('loginButton')));
      await tester.pump();

      expect(find.text('Vui lòng nhập email'), findsOneWidget);
      expect(find.text('Vui lòng nhập mật khẩu'), findsOneWidget);
      expect(fakeAuth.signInCalls, 0);
    });

    testWidgets('sai mat khau -> goi dich vu va hien SnackBar bao loi', (tester) async {
      usePhoneScreen(tester);
      await tester.pumpWidget(buildLogin());

      await tester.enterText(find.byKey(const Key('loginEmail')), FakeAuthService.validEmail);
      await tester.enterText(find.byKey(const Key('loginPassword')), 'wrongpass1');
      await tester.tap(find.byKey(const Key('loginButton')));
      await tester.pumpAndSettle();

      expect(fakeAuth.signInCalls, 1);
      expect(fakeAuth.lastEmail, FakeAuthService.validEmail);
      expect(find.text('Email hoặc mật khẩu không đúng.'), findsOneWidget);
    });
  });

  group('AuthGate (dieu huong theo vai tro)', () {
    Widget buildGate() {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider<SettingsProvider>.value(value: settings),
          ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider(fakeAuth)),
        ],
        child: const MaterialApp(home: AuthGate()),
      );
    }

    testWidgets('chua dang nhap -> hien LoginScreen', (tester) async {
      usePhoneScreen(tester);
      await tester.pumpWidget(buildGate());
      fakeAuth.emitSignedOut();
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('nguoi thue chua co phong -> hien JoinRoomScreen', (tester) async {
      usePhoneScreen(tester);
      await tester.pumpWidget(buildGate());
      fakeAuth.emitUser(
        AppUser(
          uid: 't1',
          name: 'Minh',
          email: 'minh@smarttro.vn',
          phone: '0911111111',
          role: UserRole.tenant,
          createdAt: DateTime(2026, 12, 9),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(JoinRoomScreen), findsOneWidget);
      expect(find.text('Xin chào Minh!'), findsOneWidget);
    });
  });

  group('AdaptiveShell & InvoiceBreakdownView', () {
    testWidgets('hien NavigationBar tren mobile va NavigationRail tren tablet', (tester) async {
      usePhoneScreen(tester);
      const shell = AdaptiveShell(
        selectedIndex: 0,
        onDestinationSelected: _noop,
        destinations: [
          AdaptiveDestination(
            label: 'Tab 1',
            icon: AppSvgIcon(AppIcon.home),
            selectedIcon: AppSvgIcon(AppIcon.home),
          ),
          AdaptiveDestination(
            label: 'Tab 2',
            icon: AppSvgIcon(AppIcon.invoice),
            selectedIcon: AppSvgIcon(AppIcon.invoice),
          ),
        ],
        pages: [Text('Page 1'), Text('Page 2')],
      );
      await tester.pumpWidget(const MaterialApp(home: shell));
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);

      tester.view.physicalSize = const Size(2400, 1600);
      tester.view.devicePixelRatio = 2.0;
      await tester.pumpAndSettle();
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    });

    testWidgets('hien thi dung tung dong va tong cong', (tester) async {
      final breakdown = InvoiceCalculator.calculate(
        roomPrice: 3000000,
        electricOld: 100,
        electricNew: 210,
        electricPrice: 3500,
        waterOld: 20,
        waterNew: 25,
        waterPrice: 20000,
        serviceFee: 100000,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: InvoiceBreakdownView(
              breakdown: breakdown,
              electricPrice: 3500,
              waterPrice: 20000,
            ),
          ),
        ),
      );

      expect(find.text('3.000.000 ₫'), findsOneWidget);
      expect(find.text('385.000 ₫'), findsOneWidget);
      expect(find.text('3.585.000 ₫'), findsOneWidget);
    });
  });
}

void _noop(int _) {}
