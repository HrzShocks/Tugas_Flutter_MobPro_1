import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../screens/notification/notification_screen.dart';
import '../services/notification_service.dart';

/// Tombol lonceng notifikasi Material 3 dengan Badge real-time.
class NotificationBellButton extends StatelessWidget {
  final String role;

  const NotificationBellButton({super.key, required this.role});

  @override
  Widget build(BuildContext context) {
    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final scheme = Theme.of(context).colorScheme;

    return StreamBuilder<int>(
      stream: NotificationService().watchUnreadCount(currentUid),
      builder: (context, snapshot) {
        final unreadCount = snapshot.data ?? 0;

        return IconButton.filledTonal(
          tooltip: 'Notifikasi',
          style: IconButton.styleFrom(
            backgroundColor: scheme.surfaceContainerHigh,
            foregroundColor: scheme.onSurface,
          ),
          icon: Badge.count(
            count: unreadCount,
            isLabelVisible: unreadCount > 0,
            child: Icon(
              unreadCount > 0
                  ? Icons.notifications
                  : Icons.notifications_outlined,
            ),
          ),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => NotificationScreen(role: role),
              ),
            );
          },
        );
      },
    );
  }
}
