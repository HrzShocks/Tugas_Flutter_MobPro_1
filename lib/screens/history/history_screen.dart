import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/pengumpulan_model.dart';
import '../../services/submission_service.dart';
import '../../services/task_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_palette.dart';
import '../../widgets/app_empty_state.dart';
import '../../widgets/neo_card.dart';
import '../../widgets/notification_bell_button.dart';
import '../../widgets/responsive_container.dart';
import '../../widgets/shimmer_skeleton.dart';
import '../../widgets/tactile_tap.dart';
import '../task_detail/task_detail_screen.dart';

class HistoryScreen extends StatelessWidget {
  final String? role;
  const HistoryScreen({super.key, this.role});

  @override
  Widget build(BuildContext context) {
    final activeRole = role ?? 'Siswa';
    final isSiswa = activeRole.toLowerCase() == 'siswa';
    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Scaffold(
      body: AppPalette.buildAuroraBackground(
        child: SafeArea(
          bottom: false,
          child: ResponsiveContainer(
            maxWidth: 760,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header selaras dengan tab lainnya
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Riwayat Tugas',
                              style: GoogleFonts.outfit(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isSiswa
                                  ? 'Arsip tugas yang sudah kamu kumpulkan & nilai'
                                  : 'Rekap pengumpulan & penilaian tugas siswa',
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      NotificationBellButton(role: activeRole),
                    ],
                  ),
                ),

                Expanded(
                  child: currentUid.isEmpty
                      ? const SingleChildScrollView(
                          padding: EdgeInsets.fromLTRB(24, 24, 24, 120),
                          child: AppEmptyState(
                            icon: Icons.lock_clock_rounded,
                            title: 'Sesi Tidak Ditemukan',
                            subtitle:
                                'Silakan login kembali untuk melihat riwayat tugas.',
                          ),
                        )
                      : StreamBuilder<List<PengumpulanModel>>(
                          stream: isSiswa
                              ? SubmissionService()
                                  .watchSubmissionsByStudent(currentUid)
                              : SubmissionService()
                                  .watchSubmissionsByGuru(currentUid),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const ShimmerListPlaceholder(itemCount: 4);
                            }

                            if (snapshot.hasError) {
                              return const SingleChildScrollView(
                                padding: EdgeInsets.fromLTRB(24, 24, 24, 120),
                                child: AppEmptyState(
                                  icon: Icons.cloud_off_rounded,
                                  title: 'Gagal Memuat Riwayat',
                                  subtitle:
                                      'Periksa koneksi internet Anda lalu coba buka ulang halaman ini.',
                                  iconGradient: AppPalette.roseGradient,
                                  glowColor: AppPalette.rose,
                                ),
                              );
                            }

                            final submissions = snapshot.data ?? [];
                            if (submissions.isEmpty) {
                              return SingleChildScrollView(
                                physics: const BouncingScrollPhysics(),
                                padding:
                                    const EdgeInsets.fromLTRB(24, 24, 24, 120),
                                child: AppEmptyState(
                                  icon: Icons.history_rounded,
                                  title: 'Belum Ada Riwayat',
                                  subtitle: isSiswa
                                      ? 'Tugas yang sudah kamu kumpulkan akan otomatis muncul di sini beserta nilainya.'
                                      : 'Hasil pengumpulan dan penilaian tugas siswa akan tampil otomatis di sini.',
                                  iconGradient: AppPalette.cyanGradient,
                                  glowColor: AppPalette.cyan,
                                ),
                              );
                            }

                            return ListView.separated(
                              physics: const BouncingScrollPhysics(),
                              padding:
                                  const EdgeInsets.fromLTRB(24, 4, 24, 120),
                              itemCount: submissions.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 14),
                              itemBuilder: (context, index) {
                                final sub = submissions[index];
                                final tugasId = sub.tugasId;
                                final judulTugas = sub.judulTugas.isNotEmpty
                                    ? sub.judulTugas
                                    : 'Tugas';
                                final namaMapel = sub.namaMapel.isNotEmpty
                                    ? sub.namaMapel
                                    : '-';
                                final kelas = sub.kelas;
                                final namaSiswa = sub.namaSiswa;
                                final waktuKumpul = sub.waktuKumpul.isNotEmpty
                                    ? sub.waktuKumpul
                                    : '-';
                                final nilai = sub.nilai;
                                final isGraded = nilai != null;
                                final catatanGuru = sub.catatanGuru ?? '';
                                final accent = isGraded
                                    ? AppPalette.emerald
                                    : AppPalette.amber;

                                return TactileTap(
                                  semanticLabel: 'Riwayat $judulTugas',
                                  onTap: tugasId.isEmpty
                                      ? null
                                      : () async {
                                          final task = await TaskService()
                                              .getTaskById(tugasId);
                                          if (task == null ||
                                              !context.mounted) {
                                            return;
                                          }
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  TaskDetailScreen(
                                                task: task,
                                                role: activeRole,
                                              ),
                                            ),
                                          );
                                        },
                                  child: NeoCard(
                                    accentColor: accent,
                                    padding: const EdgeInsets.all(18),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 10,
                                                        vertical: 4),
                                                decoration: BoxDecoration(
                                                  color: AppPalette.oceanBright
                                                      .withValues(
                                                    alpha: AppPalette.isDark
                                                        ? 0.20
                                                        : 0.10,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                  border: Border.all(
                                                    color: AppPalette
                                                        .oceanBright
                                                        .withValues(
                                                            alpha: 0.16),
                                                  ),
                                                ),
                                                child: Text(
                                                  kelas.isNotEmpty
                                                      ? '$namaMapel · $kelas'
                                                      : namaMapel,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: GoogleFonts.inter(
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w600,
                                                    color: AppPalette.isDark
                                                        ? const Color(
                                                            0xFF7DD3FC)
                                                        : AppPalette.oceanDeep,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 4),
                                              decoration: BoxDecoration(
                                                color: accent.withValues(
                                                  alpha: AppPalette.isDark
                                                      ? 0.22
                                                      : 0.12,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                                border: Border.all(
                                                  color: accent.withValues(
                                                      alpha: 0.28),
                                                ),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    isGraded
                                                        ? Icons.grade_rounded
                                                        : Icons
                                                            .hourglass_top_rounded,
                                                    size: 12,
                                                    color: accent,
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    isGraded
                                                        ? 'Nilai $nilai'
                                                        : 'Menunggu Nilai',
                                                    style: GoogleFonts.inter(
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: accent,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        Text(
                                          judulTugas,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.outfit(
                                            fontSize: 17,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        if (!isSiswa) ...[
                                          const SizedBox(height: 4),
                                          Text(
                                            'Dikumpulkan oleh: $namaSiswa',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.inter(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                        ],
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.check_circle_outline_rounded,
                                              size: 15,
                                              color: AppColors.statusSelesai,
                                            ),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: Text(
                                                'Dikumpulkan: $waktuKumpul',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.inter(
                                                  fontSize: 12,
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
                                              ),
                                            ),
                                            Icon(
                                              Icons.arrow_forward_ios_rounded,
                                              size: 13,
                                              color: AppColors.textSecondary,
                                            ),
                                          ],
                                        ),
                                        if (catatanGuru.isNotEmpty) ...[
                                          const SizedBox(height: 10),
                                          Container(
                                            width: double.infinity,
                                            padding: const EdgeInsets.all(10),
                                            decoration: BoxDecoration(
                                              color: AppPalette.cardSurfaceAlt,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              border: Border.all(
                                                color: AppPalette.subtleBorder,
                                              ),
                                            ),
                                            child: Text(
                                              'Feedback: "$catatanGuru"',
                                              style: GoogleFonts.inter(
                                                fontSize: 12,
                                                fontStyle: FontStyle.italic,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
