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
import '../../widgets/responsive_container.dart';
import '../../widgets/shimmer_skeleton.dart';
import '../task_detail/task_detail_screen.dart';

class NotificationScreen extends StatelessWidget {
  final String role;
  const NotificationScreen({super.key, required this.role});

  IconData _iconForType(String type) {
    switch (type) {
      case 'tugas_baru':
        return Icons.assignment_outlined;
      case 'tugas_dikumpulkan':
        return Icons.upload_file_outlined;
      case 'tugas_dinilai':
        return Icons.grade_outlined;
      default:
        return Icons.notifications_outlined;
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
    final scheme = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: scheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: const Text('Hapus Notifikasi?'),
        content: Text(
          'Notifikasi "${notif.title}" akan dihapus dari daftar Anda.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: scheme.error,
              foregroundColor: scheme.onError,
            ),
            child: const Text('Hapus'),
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

    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        title: const Text('Notifikasi'),
        leading: IconButton(
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back),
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
              child: const Text('Tandai Dibaca'),
            ),
        ],
      ),
      body: ResponsiveContainer(
        maxWidth: 760,
        child: currentUid.isEmpty
            ? const SingleChildScrollView(
                padding: EdgeInsets.all(24),
                child: AppEmptyState(
                  icon: Icons.lock_outline,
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
                    final errText = snapshot.error.toString().toLowerCase();
                    final isPermissionError =
                        errText.contains('permission-denied') ||
                            errText.contains('missing or insufficient');
                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: AppEmptyState(
                        icon: isPermissionError
                            ? Icons.lock_outline
                            : Icons.cloud_off_outlined,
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
                      physics: ClampingScrollPhysics(),
                      padding: EdgeInsets.all(24),
                      child: AppEmptyState(
                        icon: Icons.notifications_outlined,
                        title: 'Belum Ada Notifikasi',
                        subtitle:
                            'Notifikasi tugas baru, pengumpulan, dan penilaian akan muncul otomatis di sini.',
                      ),
                    );
                  }

                  return ListView.separated(
                    physics: const ClampingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
                    itemCount: notifications.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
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
                            color: scheme.errorContainer,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                'Hapus',
                                style: GoogleFonts.inter(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: scheme.onErrorContainer,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                Icons.delete_outline,
                                color: scheme.onErrorContainer,
                                size: 22,
                              ),
                            ],
                          ),
                        ),
                        child: Card(
                          elevation: 0,
                          margin: EdgeInsets.zero,
                          color: isUnread
                              ? scheme.secondaryContainer
                                  .withValues(alpha: 0.45)
                              : scheme.surfaceContainerLow,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => _handleTapNotification(context, notif),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: isUnread
                                          ? scheme.primaryContainer
                                          : scheme.surfaceContainer,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      _iconForType(notif.type),
                                      color: isUnread
                                          ? scheme.onPrimaryContainer
                                          : scheme.onSurfaceVariant,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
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
                                                  color: scheme.primary,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                            ],
                                            Expanded(
                                              child: Text(
                                                notif.title,
                                                style: GoogleFonts
                                                    .plusJakartaSans(
                                                  fontSize: 15,
                                                  fontWeight: isUnread
                                                      ? FontWeight.w700
                                                      : FontWeight.w600,
                                                  color: scheme.onSurface,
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
                                            color: scheme.onSurfaceVariant,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          notif.relativeTime,
                                          style: GoogleFonts.inter(
                                            fontSize: 12,
                                            color: isUnread
                                                ? accent
                                                : scheme.onSurfaceVariant,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Hapus Notifikasi',
                                    icon: Icon(
                                      Icons.delete_outline,
                                      size: 20,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                    onPressed: () =>
                                        _confirmAndDelete(context, notif),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
      ),
    );
  }
}
