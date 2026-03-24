import 'package:flutter/material.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../models/notification.dart';
import '../../services/notification_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<AppNotification> _notifs = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    timeago.setLocaleMessages('fr', timeago.FrMessages());
    _load();
  }

  Future<void> _load() async {
    try {
      final notifs = await NotificationService.getNotifications();
      if (mounted) setState(() { _notifs = notifs; _loading = false; });
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _markAllRead() async {
    await NotificationService.markAllAsRead();
    _load();
  }

  IconData _iconFor(String type) {
    switch (type) {
      case 'booking_confirmed': return Icons.check_circle;
      case 'booking_rejected': return Icons.cancel;
      case 'booking_cancelled': return Icons.cancel_outlined;
      case 'trip_reminder': return Icons.alarm;
      case 'payment': return Icons.payments;
      case 'message': return Icons.chat;
      default: return Icons.notifications;
    }
  }

  Color _colorFor(String type) {
    switch (type) {
      case 'booking_confirmed': return Colors.green;
      case 'booking_rejected': return Colors.red;
      case 'booking_cancelled': return Colors.orange;
      case 'trip_reminder': return Colors.blue;
      case 'payment': return Colors.purple;
      case 'message': return Colors.teal;
      default: return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (_notifs.any((n) => !n.isRead))
            TextButton(
              onPressed: _markAllRead,
              child: const Text('Tout lire'),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: _notifs.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.notifications_none, size: 64, color: theme.colorScheme.outline),
                          const SizedBox(height: 12),
                          const Text('Aucune notification'),
                        ],
                      ),
                    )
                  : ListView.separated(
                      itemCount: _notifs.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (ctx, i) {
                        final n = _notifs[i];
                        final color = _colorFor(n.type);
                        return Dismissible(
                          key: Key('notif_${n.id}'),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 16),
                            color: Colors.red,
                            child: const Icon(Icons.delete, color: Colors.white),
                          ),
                          onDismissed: (_) async {
                            await NotificationService.deleteNotification(n.id);
                            setState(() => _notifs.removeAt(i));
                          },
                          child: ListTile(
                            tileColor: n.isRead ? null : theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
                            leading: CircleAvatar(
                              backgroundColor: color.withValues(alpha: 0.15),
                              child: Icon(_iconFor(n.type), color: color, size: 20),
                            ),
                            title: Text(n.title, style: TextStyle(fontWeight: n.isRead ? FontWeight.normal : FontWeight.bold)),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(n.message),
                                Text(
                                  timeago.format(DateTime.parse(n.createdAt), locale: 'fr'),
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                            onTap: () async {
                              if (!n.isRead) {
                                await NotificationService.markAsRead(n.id);
                                setState(() => _notifs[i] = AppNotification(
                                  id: n.id,
                                  userId: n.userId,
                                  type: n.type,
                                  title: n.title,
                                  message: n.message,
                                  data: n.data,
                                  isRead: true,
                                  createdAt: n.createdAt,
                                ));
                              }
                            },
                          ),
                        );
                      },
                    ),
            ),
    );
  }
}
