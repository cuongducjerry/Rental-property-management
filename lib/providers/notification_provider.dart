import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../services/local_notification_service.dart';
import 'base_data_provider.dart';

/// Quan ly thong bao trong app + hien Local Notification khi co thong bao moi.
class NotificationProvider extends BaseDataProvider {
  NotificationProvider(super.service, {LocalNotificationService? local})
      : _local = local ?? LocalNotificationService.instance;

  final LocalNotificationService _local;

  List<AppNotification> _items = [];

  /// Cac id da thay - dung de chi hien popup cho thong bao THUC SU moi.
  final Set<String> _seenIds = {};
  bool _firstSnapshot = true;

  List<AppNotification> get items => _items;
  int get unreadCount => _items.where((n) => !n.read).length;

  @override
  void subscribe(AppUser user) {
    listenTo<List<AppNotification>>(service.notifications(user.uid), _onData);
  }

  void _onData(List<AppNotification> data) {
    _items = data;
    if (_firstSnapshot) {
      // Lan dau mo app: chi ghi nhan, khong ban popup cho thong bao cu.
      _seenIds.addAll(data.map((n) => n.id));
      _firstSnapshot = false;
      return;
    }
    for (final n in data) {
      if (_seenIds.add(n.id) && !n.read) {
        _local.show(id: n.id.hashCode & 0x7fffffff, title: n.title, body: n.body);
      }
    }
  }

  @override
  void resetData() {
    _items = [];
    _seenIds.clear();
    _firstSnapshot = true;
  }

  Future<void> markRead(AppNotification n) async {
    if (n.read) return;
    await guard(() => service.markNotificationRead(n.id));
  }

  Future<void> markAllRead() => guard(() => service.markAllNotificationsRead(
        _items.where((n) => !n.read).map((n) => n.id).toList(),
      ));

  /// Xoa ngay khoi danh sach cuc bo (bat buoc voi Dismissible) roi moi xoa tren server.
  Future<void> delete(AppNotification n) {
    _items = _items.where((x) => x.id != n.id).toList();
    safeNotify();
    return guard(() => service.deleteNotification(n.id));
  }
}
