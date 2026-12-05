import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/notification_model.dart';
import '../../services/notification_service.dart';
import '../../services/task_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_palette.dart';
import '../../widgets/app_empty_state.dart';
import '../../widgets/neo_card.dart';
import '../../widgets/responsive_container.dart';
import '../../widgets/shimmer_skeleton.dart';
import '../../widgets/tactile_tap.dart';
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

  Gradient _gradientForType(String type) {
    switch (type) {
      case 'tugas_baru':
        return AppPalette.cyanGradient;
      case 'tugas_dikumpulkan':
        return AppPalette.amberGradient;
      case 'tugas_dinilai':
        return AppPalette.emeraldGradient;
      default:
        return AppPalette.buttonGradient;
    }
  }

  Color _accentForType(String type) {
    switch (type) {
      case 'tugas_baru':
        return AppPalette.cyan;
      case 'tugas_dikumpulkan':
        return AppPalette.amber;
      case 'tugas_dinilai':
        return AppPalette.emerald;
      default:
        return AppPalette.indigo;
    }
  }

  Future<bool> _showDeleteConfirmation(
    BuildContext context,
    NotificationModel notif,
  ) async {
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
    return confirmed == true;
  }

  Future<void> _confirmAndDelete(
    BuildContext context,
    NotificationModel notif,
  ) async {
    final notifId = notif.id;
    if (notifId == null || notifId.isEmpty) return;

    final confirmed = await _showDeleteConfirmation(context, notif);
    if (!confirmed) return;

    HapticFeedback.mediumImpact();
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
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Notifikasi'),
        leading: IconButton(
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (currentUid.isNotEmpty)
            TextButton(
              onPressed: () async {
                HapticFeedback.lightImpact();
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
                  fontWeight: FontWeight.w700,
                  color: AppPalette.isDark
                      ? const Color(0xFF7DD3FC)
                      : AppPalette.oceanDeep,
                ),
              ),
            ),
        ],
      ),
      body: AppPalette.buildAuroraBackground(
        child: SafeArea(
          child: ResponsiveContainer(
            maxWidth: 760,
            child: currentUid.isEmpty
                ? const SingleChildScrollView(
                    padding: EdgeInsets.all(24),
                    child: AppEmptyState(
                      icon: Icons.lock_clock_rounded,
                      title: 'Sesi Tidak Ditemukan',
                      subtitle:
                          'Silakan login kembali untuk melihat daftar notifikasi.',
                    ),
                  )
                : StreamBuilder<List<NotificationModel>>(
                    stream: notifService.watchNotifications(currentUid),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const ShimmerListPlaceholder(
                          itemCount: 4,
                          padding: EdgeInsets.all(24),
                        );
                      }

                      if (snapshot.hasError) {
                        final errText =
                            snapshot.error.toString().toLowerCase();
                        final isPermissionError =
                            errText.contains('permission-denied') ||
                                errText.contains('missing or insufficient');
                        return SingleChildScrollView(
                          padding: const EdgeInsets.all(24),
                          child: AppEmptyState(
                            icon: isPermissionError
                                ? Icons.lock_outline_rounded
                                : Icons.cloud_off_rounded,
                            title: 'Gagal Memuat Notifikasi',
                            subtitle: isPermissionError
                                ? 'Akses koleksi notifikasi ditolak oleh aturan Firestore. Pastikan firestore.rules sudah di-publish di Firebase Console.'
                                : 'Periksa koneksi internet Anda lalu coba buka ulang halaman ini.',
                            iconGradient: AppPalette.roseGradient,
                            glowColor: AppPalette.rose,
                          ),
                        );
                      }

                      final notifications = snapshot.data ?? [];
                      if (notifications.isEmpty) {
                        return const SingleChildScrollView(
                          physics: BouncingScrollPhysics(),
                          padding: EdgeInsets.all(24),
                          child: AppEmptyState(
                            icon: Icons.notifications_none_rounded,
                            title: 'Belum Ada Notifikasi',
                            subtitle:
                                'Notifikasi tugas baru, pengumpulan, dan penilaian akan muncul otomatis di sini.',
                          ),
                        );
                      }

                      return ListView.separated(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
                        itemCount: notifications.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 14),
                        itemBuilder: (context, index) {
                          final notif = notifications[index];
                          final isUnread = !notif.isRead;
                          final accent = _accentForType(notif.type);
                          final dismissKey = ValueKey(
                            notif.id ?? 'notif_${notif.title}_$index',
                          );

                          return Dismissible(
                            key: dismissKey,
                            direction: DismissDirection.endToStart,
                            confirmDismiss: (_) =>
                                _showDeleteConfirmation(context, notif),
                            onDismissed: (_) {
                              final notifId = notif.id;
                              if (notifId != null && notifId.isNotEmpty) {
                                HapticFeedback.mediumImpact();
                                notifService.hapusNotifikasi(notifId);
                              }
                            },
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 22),
                              decoration: BoxDecoration(
                                gradient: AppPalette.roseGradient,
                                borderRadius: BorderRadius.circular(22),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text(
                                    'Hapus',
                                    style: GoogleFonts.outfit(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Icon(
                                    Icons.delete_outline_rounded,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                ],
                              ),
                            ),
                            child: TactileTap(
                              semanticLabel: 'Notifikasi ${notif.title}',
                              onTap: () =>
                                  _handleTapNotification(context, notif),
                              child: NeoCard(
                                accentColor: isUnread ? accent : null,
                                padding: const EdgeInsets.all(16),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(11),
                                      decoration: BoxDecoration(
                                        gradient: isUnread
                                            ? _gradientForType(notif.type)
                                            : null,
                                        color: isUnread
                                            ? null
                                            : AppPalette.cardSurfaceAlt,
                                        shape: BoxShape.circle,
                                        border: isUnread
                                            ? null
                                            : Border.all(
                                                color: AppPalette.subtleBorder),
                                        boxShadow: isUnread
                                            ? AppPalette.glowShadow(accent)
                                            : null,
                                      ),
                                      child: Icon(
                                        _iconForType(notif.type),
                                        color: isUnread
                                            ? Colors.white
                                            : AppColors.textSecondary,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              if (isUnread) ...[
                                                Container(
                                                  width: 8,
                                                  height: 8,
                                                  decoration: BoxDecoration(
                                                    color: accent,
                                                    shape: BoxShape.circle,
                                                  ),
                                                ),
                                                const SizedBox(width: 6),
                                              ],
                                              Expanded(
                                                child: Text(
                                                  notif.title,
                                                  style: GoogleFonts.outfit(
                                                    fontSize: 15,
                                                    fontWeight: isUnread
                                                        ? FontWeight.bold
                                                        : FontWeight.w600,
                                                    color:
                                                        AppColors.textPrimary,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            notif.description,
                                            style: GoogleFonts.inter(
                                              fontSize: 13,
                                              height: 1.4,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            notif.relativeTime,
                                            style: GoogleFonts.inter(
                                              fontSize: 12,
                                              color: isUnread
                                                  ? accent
                                                  : AppColors.textLight,
                                              fontWeight: FontWeight.w600,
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
                                      onPressed: () =>
                                          _confirmAndDelete(context, notif),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ),
      ),
    );
  }
}
