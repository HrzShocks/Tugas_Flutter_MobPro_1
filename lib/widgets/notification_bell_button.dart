import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../screens/notification/notification_screen.dart';
import '../services/notification_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_palette.dart';

/// Tombol lonceng notifikasi dengan badge jumlah belum dibaca secara real-time.
class NotificationBellButton extends StatelessWidget {
  final String role;

  const NotificationBellButton({super.key, required this.role});

  @override
  Widget build(BuildContext context) {
    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';

    return StreamBuilder<int>(
      stream: NotificationService().watchUnreadCount(currentUid),
      builder: (context, snapshot) {
        final unreadCount = snapshot.data ?? 0;

        return Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              decoration: BoxDecoration(
                color: AppPalette.cardSurface,
                shape: BoxShape.circle,
                border: Border.all(color: AppPalette.subtleBorder),
                boxShadow: AppPalette.cardShadow,
              ),
              child: IconButton(
                tooltip: 'Notifikasi',
                icon: Icon(
                  unreadCount > 0
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_none_rounded,
                  color: AppColors.textPrimary,
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => NotificationScreen(role: role),
                    ),
                  );
                },
              ),
            ),
            if (unreadCount > 0)
              Positioned(
                right: 2,
                top: 2,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 18,
                      minHeight: 18,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.statusBelum,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppPalette.cardSurface,
                        width: 1.5,
                      ),
                    ),
                    child: Text(
                      unreadCount > 9 ? '9+' : '$unreadCount',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
