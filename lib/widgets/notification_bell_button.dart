import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../screens/notification/notification_screen.dart';
import '../services/notification_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_palette.dart';
import 'tactile_tap.dart';

/// Tombol lonceng notifikasi bergaya 3D Tactile Emerald dengan badge oranye ceria.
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

        return TactileTap(
          semanticLabel: unreadCount > 0
              ? 'Notifikasi ($unreadCount belum dibaca)'
              : 'Notifikasi',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => NotificationScreen(role: role),
              ),
            );
          },
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: AppPalette.isDark
                      ? const Color(0xFF041412)
                      : const Color(0xFF99E6DA),
                  borderRadius: BorderRadius.circular(16),
                ),
                padding: const EdgeInsets.only(bottom: 3),
                child: Container(
                  width: 46,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppPalette.cardSurface,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: AppPalette.subtleBorder,
                      width: 1.5,
                    ),
                  ),
                  child: Icon(
                    unreadCount > 0
                        ? Icons.notifications_active_rounded
                        : Icons.notifications_none_rounded,
                    size: 22,
                    color: unreadCount > 0
                        ? AppPalette.amber
                        : AppColors.textPrimary,
                  ),
                ),
              ),
              if (unreadCount > 0)
                Positioned(
                  right: -3,
                  top: -3,
                  child: IgnorePointer(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 2,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 19,
                        minHeight: 19,
                      ),
                      decoration: BoxDecoration(
                        color: AppPalette.amber,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppPalette.canvasBg,
                          width: 2,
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
          ),
        );
      },
    );
  }
}
