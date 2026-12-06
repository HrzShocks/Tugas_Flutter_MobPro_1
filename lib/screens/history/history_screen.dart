import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/pengumpulan_model.dart';
import '../../services/submission_service.dart';
import '../../services/task_service.dart';
import '../../utils/app_palette.dart';
import '../../widgets/app_empty_state.dart';
import '../../widgets/neo_card.dart';
import '../../widgets/notification_bell_button.dart';
import '../../widgets/responsive_container.dart';
import '../../widgets/shimmer_skeleton.dart';
import '../task_detail/task_detail_screen.dart';

class HistoryScreen extends StatelessWidget {
  final String? role;
  const HistoryScreen({super.key, this.role});

  @override
  Widget build(BuildContext context) {
    final activeRole = role ?? 'Siswa';
    final isSiswa = activeRole.toLowerCase() == 'siswa';
    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        bottom: false,
        child: ResponsiveContainer(
          maxWidth: 760,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Riwayat Tugas',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                              color: scheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isSiswa
                                ? 'Arsip tugas yang sudah kamu kumpulkan & nilai'
                                : 'Rekap pengumpulan & penilaian tugas siswa',
                            style: GoogleFonts.inter(
                              fontSize: 13.5,
                              color: scheme.onSurfaceVariant,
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
                        padding: EdgeInsets.fromLTRB(24, 24, 24, 24),
                        child: AppEmptyState(
                          icon: Icons.lock_outline,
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
                              padding: EdgeInsets.fromLTRB(24, 24, 24, 24),
                              child: AppEmptyState(
                                icon: Icons.cloud_off_outlined,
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
                              physics: const ClampingScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                              child: AppEmptyState(
                                icon: Icons.history_outlined,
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
                            physics: const ClampingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
                            itemCount: submissions.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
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

                              return NeoCard(
                                borderRadius: 16,
                                padding: EdgeInsets.zero,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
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
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              width: 40,
                                              height: 40,
                                              decoration: BoxDecoration(
                                                color: isGraded
                                                    ? scheme.tertiaryContainer
                                                    : scheme.secondaryContainer,
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              child: Icon(
                                                isGraded
                                                    ? Icons
                                                        .workspace_premium_outlined
                                                    : Icons.schedule_outlined,
                                                size: 20,
                                                color: isGraded
                                                    ? scheme.onTertiaryContainer
                                                    : scheme
                                                        .onSecondaryContainer,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    judulTugas,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: GoogleFonts
                                                        .plusJakartaSans(
                                                      fontSize: 15.5,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: scheme.onSurface,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    kelas.isNotEmpty
                                                        ? '$namaMapel • $kelas'
                                                        : namaMapel,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: GoogleFonts.inter(
                                                      fontSize: 12.5,
                                                      color: scheme
                                                          .onSurfaceVariant,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 9,
                                                vertical: 5,
                                              ),
                                              decoration: BoxDecoration(
                                                color: isGraded
                                                    ? AppPalette.emerald
                                                        .withValues(alpha: 0.14)
                                                    : AppPalette.amber
                                                        .withValues(
                                                            alpha: 0.14),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                isGraded
                                                    ? 'Nilai: $nilai'
                                                    : 'Menunggu Nilai',
                                                style: GoogleFonts.inter(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: isGraded
                                                      ? AppPalette.emerald
                                                      : AppPalette.amber,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (!isSiswa) ...[
                                          const SizedBox(height: 10),
                                          Text(
                                            'Dikumpulkan oleh: $namaSiswa',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.inter(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: scheme.onSurface,
                                            ),
                                          ),
                                        ],
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.check_circle_outline,
                                              size: 15,
                                              color: AppPalette.emerald,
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
                                                      scheme.onSurfaceVariant,
                                                ),
                                              ),
                                            ),
                                            Icon(
                                              Icons.chevron_right,
                                              size: 18,
                                              color: scheme.onSurfaceVariant,
                                            ),
                                          ],
                                        ),
                                        if (catatanGuru.isNotEmpty) ...[
                                          const SizedBox(height: 10),
                                          Container(
                                            width: double.infinity,
                                            padding: const EdgeInsets.all(10),
                                            decoration: BoxDecoration(
                                              color: scheme.surfaceContainer,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: Text(
                                              'Feedback: "$catatanGuru"',
                                              style: GoogleFonts.inter(
                                                fontSize: 12,
                                                fontStyle: FontStyle.italic,
                                                color: scheme.onSurfaceVariant,
                                              ),
                                            ),
                                          ),
                                        ],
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
            ],
          ),
        ),
      ),
    );
  }
}
