import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_express/core/widgets/global_alert_overlay.dart';
import 'package:intl/intl.dart';
import '../../../core/app_theme.dart';
import '../../../models/notification_model.dart';
import '../../../services/notification_service.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/loading_state.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(notificationsStreamProvider);

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        title: const Text(
          'Notifications',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: AppColors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        actions: [
          TextButton(
            onPressed: () {
              ref
                  .read(notificationServiceProvider)
                  .simulateNotification(
                    title: 'Test Order Update',
                    body: 'Your delicious food is being prepared! 🍳',
                    type: NotificationType.orderUpdate,
                  );
              // Trigger the in-app alert simulation too
              ref.read(globalAlertProvider.notifier).state = NotificationModel(
                id: 'test_${DateTime.now().millisecondsSinceEpoch}',
                title: 'Test Order Update',
                body: 'Your delicious food is being prepared! 🍳',
                createdAt: DateTime.now(),
                type: NotificationType.orderUpdate,
              );
            },
            child: const Text(
              'Test Alert',
              style: TextStyle(color: Colors.blue),
            ),
          ),
          TextButton(
            onPressed: () =>
                ref.read(notificationServiceProvider).markAllAsRead(),
            child: const Text(
              'Mark all as read',
              style: TextStyle(color: AppColors.crimson),
            ),
          ),
        ],
      ),
      body: notificationsAsync.when(
        data: (notifications) {
          if (notifications.isEmpty) {
            return const EmptyState(
              title: 'No notifications',
              message: 'You\'ll see updates about your orders and offers here.',
              icon: '🔔',
            );
          }
          return ListView.builder(
            itemCount: notifications.length,
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemBuilder: (context, index) {
              final notification = notifications[index];
              return _NotificationTile(notification: notification);
            },
          );
        },
        loading: () => const LoadingState(message: 'Loading notifications...'),
        error: (e, s) => Center(child: Text('Error: $e')),
      ),
    );
  }
}

class _NotificationTile extends ConsumerWidget {
  final NotificationModel notification;

  const _NotificationTile({required this.notification});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: notification.isRead
            ? AppColors.white
            : AppColors.blush.withOpacity(0.5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: notification.isRead
              ? Colors.grey[200]!
              : AppColors.crimson.withOpacity(0.1),
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: _getIconColor(notification.type).withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(
            _getIcon(notification.type),
            color: _getIconColor(notification.type),
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                notification.title,
                style: TextStyle(
                  fontWeight: notification.isRead
                      ? FontWeight.w600
                      : FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ),
            if (!notification.isRead)
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.crimson,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              notification.body,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              DateFormat('MMM dd, hh:mm a').format(notification.createdAt),
              style: TextStyle(color: AppColors.textMuted, fontSize: 11),
            ),
          ],
        ),
        onTap: () {
          if (!notification.isRead) {
            ref.read(notificationServiceProvider).markAsRead(notification.id);
          }
          // Handle navigation based on type
        },
      ),
    );
  }

  IconData _getIcon(NotificationType type) {
    switch (type) {
      case NotificationType.orderUpdate:
        return Icons.delivery_dining;
      case NotificationType.allergyWarning:
        return Icons.warning_amber_rounded;
      case NotificationType.promotion:
        return Icons.local_offer_outlined;
      case NotificationType.reminder:
        return Icons.access_time;
    }
  }

  Color _getIconColor(NotificationType type) {
    switch (type) {
      case NotificationType.orderUpdate:
        return Colors.blue;
      case NotificationType.allergyWarning:
        return Colors.orange;
      case NotificationType.promotion:
        return Colors.purple;
      case NotificationType.reminder:
        return Colors.green;
    }
  }
}
