import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../models/app_notification.dart';
import '../../providers/notification_provider.dart';
import '../../widgets/common_widgets.dart';

/// Nut chuong thong bao tren AppBar, co Badge so thong bao chua doc.
class NotificationBell extends StatelessWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context) {
    final unread = context.select<NotificationProvider, int>((p) => p.unreadCount);
    return IconButton(
      tooltip: 'Thông báo',
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const NotificationsScreen()),
      ),
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text(unread > 99 ? '99+' : '$unread'),
        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }
}

/// Man hinh danh sach thong bao.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  IconData _iconOf(String type) {
    switch (type) {
      case NotificationType.invoice:
        return Icons.receipt_long;
      case NotificationType.payment:
        return Icons.payments_outlined;
      case NotificationType.issue:
        return Icons.build_circle_outlined;
      case NotificationType.chat:
        return Icons.chat_bubble_outline;
      default:
        return Icons.meeting_room_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NotificationProvider>();
    final items = provider.items;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Thông báo'),
        actions: [
          if (provider.unreadCount > 0)
            TextButton(
              onPressed: provider.markAllRead,
              child: const Text('Đọc tất cả'),
            ),
        ],
      ),
      body: items.isEmpty
          ? const EmptyView(
              icon: Icons.notifications_none,
              message: 'Chưa có thông báo nào',
            )
          : ListView.separated(
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final AppNotification n = items[index];
                final scheme = Theme.of(context).colorScheme;
                return Dismissible(
                  key: ValueKey(n.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    color: scheme.error,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    child: Icon(Icons.delete, color: scheme.onError),
                  ),
                  onDismissed: (_) => provider.delete(n),
                  child: ListTile(
                    tileColor: n.read ? null : scheme.primaryContainer.withValues(alpha: 0.35),
                    leading: CircleAvatar(child: Icon(_iconOf(n.type))),
                    title: Text(
                      n.title,
                      style: TextStyle(fontWeight: n.read ? FontWeight.normal : FontWeight.bold),
                    ),
                    subtitle: Text('${n.body}\n${Formatters.relative(n.createdAt)}'),
                    isThreeLine: true,
                    onTap: () => provider.markRead(n),
                  ),
                );
              },
            ),
    );
  }
}
