import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app.dart';
// File nay duoc sinh tu dong boi lenh `flutterfire configure` (xem README).
import 'firebase_options.dart';
import 'providers/settings_provider.dart';
import 'services/auth_service.dart';
import 'services/firestore_service.dart';
import 'services/local_notification_service.dart';
import 'services/preferences_service.dart';

/// Diem khoi dong ung dung SmartTro.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Ket noi Firebase (Auth + Firestore).
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // 2. Khoi tao thong bao cuc bo + xin quyen hien thong bao.
  await LocalNotificationService.instance.init();

  // 3. Doc cai dat cuc bo (che do toi, email da ghi nho) truoc khi ve giao dien
  //    de tranh nhay giao dien.
  final settings = SettingsProvider(PreferencesService());
  await settings.load();

  runApp(SmartTroApp(
    authService: FirebaseAuthService(),
    firestoreService: FirestoreService(),
    settings: settings,
  ));
}
