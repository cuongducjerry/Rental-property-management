import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Hien thi thong bao he thong (Local Notification) tren thiet bi.
///
/// Khi co thong bao moi trong Firestore danh cho nguoi dung hien tai,
/// NotificationProvider goi [show] de hien popup tren thanh thong bao.
class LocalNotificationService {
  LocalNotificationService._();

  static final LocalNotificationService instance = LocalNotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const _channelId = 'smarttro_channel';
  static const _channelName = 'Thông báo SmartTro';
  static const _channelDescription = 'Hóa đơn, thanh toán, sự cố và tin nhắn';

  /// Khoi tao plugin va xin quyen POST_NOTIFICATIONS (Android 13+).
  Future<void> init() async {
    if (_initialized || kIsWeb) return;
    try {
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      );
      await _plugin.initialize(settings: settings);

      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      _initialized = true;
    } catch (e) {
      // Khong de loi thong bao lam crash ung dung.
      debugPrint('LocalNotificationService.init error: $e');
    }
  }

  /// Hien thi mot thong bao.
  Future<void> show({required int id, required String title, required String body}) async {
    if (!_initialized) return;
    try {
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      );
      await _plugin.show(id: id, title: title, body: body, notificationDetails: details);
    } catch (e) {
      debugPrint('LocalNotificationService.show error: $e');
    }
  }
}
