import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../core/constants.dart';
import '../core/formatters.dart';
import '../models/contract.dart';
import '../models/invoice.dart';

class LocalNotificationService {
  LocalNotificationService._();

  static final LocalNotificationService instance = LocalNotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const _channelId = 'smarttro_channel';
  static const _channelName = 'Thông báo SmartTro';
  static const _channelDescription = 'Hóa đơn, thanh toán, hợp đồng, sự cố và tin nhắn';

  Future<void> init() async {
    if (_initialized || kIsWeb) return;
    try {
      tzdata.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Asia/Ho_Chi_Minh'));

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
      debugPrint('LocalNotificationService.init error: $e');
    }
  }

  NotificationDetails get _details => const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      );

  Future<void> show({
    required int id,
    required String title,
    required String body,
  }) async {
    if (!_initialized) return;
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: _details,
      );
    } catch (e) {
      debugPrint('LocalNotificationService.show error: $e');
    }
  }

  Future<void> scheduleReminder({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledAt,
  }) async {
    if (!_initialized || scheduledAt.isBefore(DateTime.now())) return;
    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tz.TZDateTime.from(scheduledAt, tz.local),
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (e) {
      debugPrint('LocalNotificationService.scheduleReminder error: $e');
    }
  }

  Future<void> cancelReminder(int id) async {
    if (!_initialized) return;
    try {
      await _plugin.cancel(id: id);
    } catch (e) {
      debugPrint('LocalNotificationService.cancelReminder error: $e');
    }
  }

  Future<void> syncInvoiceReminders(
    List<Invoice> invoices, {
    required bool isLandlord,
  }) async {
    if (!_initialized || isLandlord) return;
    for (final inv in invoices) {
      final preDueId = ('inv_pre_${inv.id}').hashCode & 0x7fffffff;
      final dueId = ('inv_due_${inv.id}').hashCode & 0x7fffffff;
      if (inv.status == InvoiceStatus.paid) {
        await cancelReminder(preDueId);
        await cancelReminder(dueId);
        continue;
      }
      if (inv.status == InvoiceStatus.unpaid) {
        final preDue = inv.dueDate.subtract(const Duration(days: 2));
        final preTime = DateTime(preDue.year, preDue.month, preDue.day, 9, 0);
        final dueTime = DateTime(inv.dueDate.year, inv.dueDate.month, inv.dueDate.day, 9, 0);
        await scheduleReminder(
          id: preDueId,
          title: 'Sắp đến hạn đóng tiền phòng ${inv.roomName}',
          body: 'Hóa đơn ${Formatters.monthLabel(inv.month)} (${Formatters.vnd(inv.total)}) đến hạn sau 2 ngày.',
          scheduledAt: preTime,
        );
        await scheduleReminder(
          id: dueId,
          title: 'Hạn thanh toán phòng ${inv.roomName}',
          body: 'Hôm nay là hạn đóng hóa đơn ${Formatters.monthLabel(inv.month)} (${Formatters.vnd(inv.total)}).',
          scheduledAt: dueTime,
        );
      }
    }
  }

  Future<void> syncContractReminders(List<Contract> contracts) async {
    if (!_initialized) return;
    for (final c in contracts) {
      final id = ('contract_exp_${c.id}').hashCode & 0x7fffffff;
      if (!c.isActive) {
        await cancelReminder(id);
        continue;
      }
      final remindDate = c.endDate.subtract(const Duration(days: 7));
      final at = DateTime(remindDate.year, remindDate.month, remindDate.day, 9, 0);
      await scheduleReminder(
        id: id,
        title: 'Hợp đồng phòng ${c.roomName} sắp hết hạn',
        body: 'Hợp đồng với ${c.tenantName} hết hạn vào ${Formatters.date(c.endDate)}.',
        scheduledAt: at,
      );
    }
  }

  Future<void> scheduleMonthlyMeterReminder({required bool isLandlord}) async {
    if (!_initialized || !isLandlord) return;
    final now = DateTime.now();
    var target = DateTime(now.year, now.month, 28, 9, 0);
    if (target.isBefore(now)) {
      target = DateTime(now.year, now.month + 1, 28, 9, 0);
    }
    await scheduleReminder(
      id: 990028,
      title: 'Nhắc lịch chốt số điện nước',
      body: 'Đã đến cuối tháng, hãy ghi chỉ số điện nước và lập hóa đơn cho các phòng.',
      scheduledAt: target,
    );
  }
}
