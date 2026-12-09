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
import 'package:smart_tro/widgets/invoice_breakdown_view.dart';

/// AuthService gia lap - khong can Firebase khi chay Widget Test.
class FakeAuthService implements AuthService {
  final _authController = StreamController<String?>.broadcast();
  final _profileController = StreamController<AppUser?>.broadcast();

  /// Tai khoan hop le duy nhat de test dang nhap.
  static const validEmail = 'chutro@smarttro.vn';
  static const validPassword = '123456';

  String? lastEmail;
  String? lastPassword;
  int signInCalls = 0;

  /// Dang nhap mot nguoi dung gia lap (phat uid + ho so).
  void emitUser(AppUser user) {
    _authController.add(user.uid);
    // Ho so den sau uid, giong Firestore thuc te.
    scheduleMicrotask(() => _profileController.add(user));
  }

  void emitSignedOut() => _authController.add(null);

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

  /// Gia lap man hinh dien thoai 360x800 (logical px) de moi nut deu nam trong man hinh.
  void usePhoneScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
  }

  /// Bao LoginScreen voi cac Provider can thiet.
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
      // Form khong hop le -> khong goi dich vu dang nhap.
      expect(fakeAuth.signInCalls, 0);
    });

    testWidgets('bao loi email sai dinh dang va mat khau qua ngan', (tester) async {
      usePhoneScreen(tester);
      await tester.pumpWidget(buildLogin());

      await tester.enterText(find.byKey(const Key('loginEmail')), 'abc@');
      await tester.enterText(find.byKey(const Key('loginPassword')), '123');
      await tester.tap(find.byKey(const Key('loginButton')));
      await tester.pump();

      expect(find.text('Email không hợp lệ'), findsOneWidget);
      expect(find.text('Mật khẩu tối thiểu 6 ký tự'), findsOneWidget);
    });

    testWidgets('sai mat khau -> goi dich vu va hien SnackBar bao loi', (tester) async {
      usePhoneScreen(tester);
      await tester.pumpWidget(buildLogin());

      await tester.enterText(find.byKey(const Key('loginEmail')), FakeAuthService.validEmail);
      await tester.enterText(find.byKey(const Key('loginPassword')), 'wrongpass');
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
      await tester.pump();
      await tester.pump();

      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('nguoi thue chua co phong -> hien man hinh nhap ma phong', (tester) async {
      usePhoneScreen(tester);
      await tester.pumpWidget(buildGate());

      fakeAuth.emitUser(AppUser(
        uid: 'tenant-1',
        name: 'Tran Thi B',
        email: 'b@gmail.com',
        phone: '0987654321',
        role: UserRole.tenant,
        createdAt: DateTime(2026, 12, 1),
      ));
      await tester.pump();
      await tester.pump();

      expect(find.byType(JoinRoomScreen), findsOneWidget);
      expect(find.text('Xin chào Tran Thi B!'), findsOneWidget);
    });
  });

  testWidgets('InvoiceBreakdownView hien thi dung tong tien', (tester) async {
    final breakdown = InvoiceCalculator.calculate(
      roomPrice: 3000000,
      electricOld: 1200,
      electricNew: 1350,
      electricPrice: 3500,
      waterOld: 300,
      waterNew: 308,
      waterPrice: 20000,
      serviceFee: 100000,
    );

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: InvoiceBreakdownView(
          breakdown: breakdown,
          electricPrice: 3500,
          waterPrice: 20000,
        ),
      ),
    ));

    expect(find.text('3.785.000 ₫'), findsOneWidget); // Tong cong
    expect(find.text('525.000 ₫'), findsOneWidget); // Tien dien 150 kWh
    expect(find.text('160.000 ₫'), findsOneWidget); // Tien nuoc 8 m3
    expect(find.text('Phí khác'), findsNothing); // Khong co phi khac thi an dong
  });
}
