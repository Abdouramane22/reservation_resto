import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/errors/app_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../models/app_notification.dart';
import '../../services/notification_service.dart';
import '../../widgets/common_widgets.dart';
import '../student/recharge_history_screen.dart';
import '../student/ticket_qr_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final NotificationService _service = context.read<NotificationService>();
  late final Stream<List<AppNotification>> _stream = _service.notifications();
  bool _working = false;

  Future<void> _open(AppNotification item) async {
    try {
      if (!item.read) await _service.marquerLue(item.id);
      if (!mounted) return;
      final Widget? destination = switch (item.destinationType) {
        'ticket' when item.destinationId != null =>
          TicketQrScreen(ticketId: item.destinationId!),
        'recharges' => const RechargeHistoryScreen(),
        _ => null,
      };
      if (destination != null) {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => destination),
        );
      }
    } catch (e) {
      if (mounted) showSnack(context, userMessage(e), error: true);
    }
  }

  Future<void> _markAll() async {
    setState(() => _working = true);
    try {
      await _service.toutMarquerLu();
    } catch (e) {
      if (mounted) showSnack(context, userMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Notifications'),
      actions: [
        TextButton(
          onPressed: _working ? null : _markAll,
          child: const Text('Tout lire'),
        ),
      ],
    ),
    body: StreamBody<List<AppNotification>>(
      stream: _stream,
      emptyIcon: Icons.notifications_none_outlined,
      emptyMessage: 'Vous n’avez aucune notification.',
      builder: (context, items) => ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 6),
        itemBuilder: (context, index) {
          final item = items[index];
          return Card(
            child: ListTile(
              onTap: () => _open(item),
              leading: CircleAvatar(
                backgroundColor: item.read
                    ? AppColors.surface
                    : AppColors.primary.withValues(alpha: .10),
                child: Icon(
                  item.category == 'order'
                      ? Icons.restaurant_outlined
                      : Icons.notifications_outlined,
                  color: item.read ? AppColors.muted : AppColors.primary,
                ),
              ),
              title: Text(
                item.title,
                style: TextStyle(
                  fontWeight: item.read ? FontWeight.w500 : FontWeight.w700,
                ),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(item.body),
              ),
              trailing: item.read
                  ? null
                  : const Icon(
                      Icons.circle,
                      size: 9,
                      color: AppColors.primary,
                    ),
            ),
          );
        },
      ),
    ),
  );
}

class NotificationButton extends StatelessWidget {
  const NotificationButton({super.key});

  @override
  Widget build(BuildContext context) {
    final service = context.read<NotificationService>();
    return StreamBuilder<List<AppNotification>>(
      stream: service.notifications(limite: 50),
      builder: (context, snapshot) {
        final unread = snapshot.data?.where((item) => !item.read).length ?? 0;
        return IconButton(
          tooltip: 'Notifications',
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const NotificationsScreen(),
            ),
          ),
          icon: Badge(
            isLabelVisible: unread > 0,
            label: Text('$unread'),
            child: const Icon(Icons.notifications_outlined),
          ),
        );
      },
    );
  }
}
