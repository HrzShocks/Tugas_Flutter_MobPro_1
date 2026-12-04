import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/task_model.dart';
import '../../utils/app_colors.dart';
import '../../widgets/neo_card.dart';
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
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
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

            Expanded(
              child: currentUid.isEmpty
                  ? Center(
                      child: Text(
                        'Sesi tidak ditemukan',
                        style:
                            GoogleFonts.inter(color: AppColors.textSecondary),
                      ),
                    )
                  : StreamBuilder<QuerySnapshot>(
                      stream: isSiswa
                          ? FirebaseFirestore.instance
                              .collection('pengumpulan_tugas')
                              .where('siswa_id', isEqualTo: currentUid)
                              .snapshots()
                          : FirebaseFirestore.instance
                              .collection('pengumpulan_tugas')
                              .where('guru_id', isEqualTo: currentUid)
                              .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }

                        final docs = snapshot.data?.docs ?? [];
                        if (docs.isEmpty) {
                          return Center(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 32),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(18),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary
                                          .withValues(alpha: 0.1),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.history_rounded,
                                      size: 40,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Belum Ada Riwayat',
                                    style: GoogleFonts.outfit(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    isSiswa
                                        ? 'Tugas yang sudah kamu kumpulkan akan otomatis muncul di sini.'
                                        : 'Hasil pengumpulan tugas siswa akan tampil di sini.',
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

                        return ListView.separated(
                          padding: const EdgeInsets.fromLTRB(24, 4, 24, 120),
                          itemCount: docs.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 14),
                          itemBuilder: (context, index) {
                            final data =
                                docs[index].data() as Map<String, dynamic>;
                            final tugasId =
                                data['tugas_id']?.toString() ?? '';
                            final judulTugas =
                                data['judul_tugas']?.toString() ?? 'Tugas';
                            final namaMapel =
                                data['nama_mapel']?.toString() ?? '-';
                            final kelas = data['kelas']?.toString() ?? '';
                            final namaSiswa =
                                data['nama_siswa']?.toString() ?? 'Siswa';
                            final waktuKumpul =
                                data['waktu_kumpul']?.toString() ?? '-';
                            final nilai = data['nilai']?.toString();
                            final catatanGuru =
                                data['catatan_guru']?.toString() ?? '';

                            return GestureDetector(
                              onTap: tugasId.isEmpty
                                  ? null
                                  : () async {
                                      final taskDoc = await FirebaseFirestore
                                          .instance
                                          .collection('tugas')
                                          .doc(tugasId)
                                          .get();
                                      if (!taskDoc.exists || !context.mounted) {
                                        return;
                                      }
                                      final task = TaskModel.fromFirestore(
                                          taskDoc.data()!, taskDoc.id);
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
                                padding: const EdgeInsets.all(18),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: AppColors.primary
                                                .withValues(alpha: 0.12),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            kelas.isNotEmpty
                                                ? '$namaMapel • $kelas'
                                                : namaMapel,
                                            style: GoogleFonts.inter(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        ),
                                        const Spacer(),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: nilai != null
                                                ? AppColors.statusSelesai
                                                    .withValues(alpha: 0.14)
                                                : const Color(0xFFF59E0B)
                                                    .withValues(alpha: 0.14),
                                            borderRadius:
                                                BorderRadius.circular(20),
                                          ),
                                          child: Text(
                                            nilai != null
                                                ? 'Nilai: $nilai'
                                                : 'Menunggu Nilai',
                                            style: GoogleFonts.inter(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: nilai != null
                                                  ? AppColors.statusSelesai
                                                  : const Color(0xFFF59E0B),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      judulTugas,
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
                                            style: GoogleFonts.inter(
                                              fontSize: 12,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (catatanGuru.isNotEmpty) ...[
                                      const SizedBox(height: 8),
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: AppColors.background,
                                          borderRadius:
                                              BorderRadius.circular(10),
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
    );
  }
}