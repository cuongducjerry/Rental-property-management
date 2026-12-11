import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../models/app_notification.dart';
import '../../providers/notification_provider.dart';
import '../../widgets/app_svg_icon.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/responsive_layout.dart';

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
        child: const AppSvgIcon(AppIcon.bell, size: 22),
      ),
    );
  }
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  AppIcon _iconOf(String type) {
    switch (type) {
      case NotificationType.invoice:
        return AppIcon.invoice;
      case NotificationType.payment:
        return AppIcon.qr;
      case NotificationType.issue:
        return AppIcon.issue;
      case NotificationType.chat:
        return AppIcon.chat;
      case NotificationType.contract:
        return AppIcon.contract;
      default:
        return AppIcon.room;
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
      body: ResponsiveCenter(
        maxWidth: 760,
        child: items.isEmpty
            ? const EmptyView(
                icon: AppIcon.bell,
                message: 'Chưa có thông báo nào',
              )
            : ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final AppNotification n = items[index];
                  final scheme = Theme.of(context).colorScheme;
                  return Dismissible(
                    key: ValueKey(n.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        color: scheme.error,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      child: const AppSvgIcon(AppIcon.trash, color: Colors.white),
                    ),
                    onDismissed: (_) => provider.delete(n),
                    child: Card(
                      color: n.read
                          ? null
                          : scheme.primary.withValues(alpha: 0.06),
                      child: ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: (n.read ? scheme.outline : scheme.primary)
                                .withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: AppSvgIcon(
                            _iconOf(n.type),
                            size: 20,
                            color: n.read ? scheme.onSurface.withValues(alpha: 0.6) : scheme.primary,
                          ),
                        ),
                        title: Text(
                          n.title,
                          style: TextStyle(
                            fontWeight: n.read ? FontWeight.w500 : FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          '${n.body}\n${Formatters.dateTime(n.createdAt)}',
                        ),
                        isThreeLine: true,
                        onTap: () => provider.markRead(n),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
