import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/notification_model.dart';
import '../../services/notification_service.dart';
import '../../services/task_service.dart';
import '../../utils/app_colors.dart';
import '../task_detail/task_detail_screen.dart';

class NotificationScreen extends StatelessWidget {
  final String role;
  const NotificationScreen({super.key, required this.role});

  IconData _iconForType(String type) {
    switch (type) {
      case 'tugas_baru':
        return Icons.assignment_add;
      case 'tugas_dikumpulkan':
        return Icons.upload_file_rounded;
      case 'tugas_dinilai':
        return Icons.grade_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    NotificationModel notif,
  ) async {
    final notifId = notif.id;
    if (notifId == null || notifId.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Hapus Notifikasi?',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        content: Text(
          'Notifikasi "${notif.title}" akan dihapus dari daftar Anda.',
          style: GoogleFonts.inter(
            fontSize: 14,
            color: AppColors.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              'BATAL',
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.bold,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.statusBelum,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              'HAPUS',
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    await NotificationService().hapusNotifikasi(notifId);
  }

  Future<void> _handleTapNotification(
    BuildContext context,
    NotificationModel notif,
  ) async {
    if (!notif.isRead && notif.id != null) {
      await NotificationService().tandaiDibaca(notif.id!);
    }

    final taskId = notif.relatedTaskId;
    if (taskId == null || taskId.isEmpty) return;

    final task = await TaskService().getTaskById(taskId);
    if (task == null || !context.mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TaskDetailScreen(task: task, role: role),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final notifService = NotificationService();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifikasi'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (currentUid.isNotEmpty)
            TextButton(
              onPressed: () async {
                await notifService.tandaiSemuaDibaca(currentUid);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('Semua notifikasi ditandai dibaca'),
                    backgroundColor: AppColors.statusSelesai,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              child: Text(
                'Tandai Dibaca',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ),
        ],
      ),
      body: currentUid.isEmpty
          ? Center(
              child: Text(
                'Sesi tidak ditemukan',
                style: GoogleFonts.inter(color: AppColors.textSecondary),
              ),
            )
          : StreamBuilder<List<NotificationModel>>(
              stream: notifService.watchNotifications(currentUid),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final notifications = snapshot.data ?? [];
                if (notifications.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.notifications_none_rounded,
                              size: 44,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Belum Ada Notifikasi',
                            style: GoogleFonts.outfit(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Notifikasi tugas baru, pengumpulan, dan penilaian akan muncul otomatis di sini.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(24),
                  itemCount: notifications.length,
                  itemBuilder: (context, index) {
                    final notif = notifications[index];
                    final isUnread = !notif.isRead;

                    return GestureDetector(
                      onTap: () => _handleTapNotification(context, notif),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isUnread
                              ? AppColors.primaryLight.withValues(alpha: 0.5)
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isUnread
                                ? AppColors.primary.withValues(alpha: 0.3)
                                : AppColors.border,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: isUnread
                                    ? AppColors.primary
                                    : AppColors.surface,
                                shape: BoxShape.circle,
                                border: isUnread
                                    ? null
                                    : Border.all(color: AppColors.border),
                              ),
                              child: Icon(
                                _iconForType(notif.type),
                                color: isUnread
                                    ? Colors.white
                                    : AppColors.textSecondary,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    notif.title,
                                    style: GoogleFonts.inter(
                                      fontWeight: isUnread
                                          ? FontWeight.bold
                                          : FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    notif.description,
                                    style: GoogleFonts.inter(
                                      fontSize: 13,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    notif.relativeTime,
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Hapus Notifikasi',
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                size: 20,
                                color: AppColors.textLight,
                              ),
                              onPressed: () => _confirmDelete(context, notif),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
