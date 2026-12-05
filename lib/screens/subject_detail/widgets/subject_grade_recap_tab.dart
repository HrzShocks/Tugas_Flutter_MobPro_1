import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../models/pengumpulan_model.dart';
import '../../../models/task_model.dart';
import '../../../utils/app_colors.dart';
import '../../../utils/app_palette.dart';
import '../../../widgets/app_empty_state.dart';
import '../../../widgets/neo_card.dart';

/// Kalkulator murni untuk rekap nilai, rata-rata kelas, dan ekspor CSV.
class GradeRecapCalculator {
  static double? parseNumericScore(String? raw) {
    if (raw == null) return null;
    final cleaned = raw.trim().replaceAll(',', '.');
    if (cleaned.isEmpty) return null;
    return double.tryParse(cleaned);
  }

  static double? averageScore(Iterable<String?> grades) {
    final values = grades
        .map(parseNumericScore)
        .whereType<double>()
        .toList();
    if (values.isEmpty) return null;
    final sum = values.fold<double>(0, (acc, v) => acc + v);
    return sum / values.length;
  }

  static double completionRate(int completed, int total) {
    if (total <= 0) return 0.0;
    return (completed / total).clamp(0.0, 1.0);
  }

  static String formatAverage(double? avg) {
    if (avg == null) return '-';
    return avg % 1 == 0 ? avg.toInt().toString() : avg.toStringAsFixed(1);
  }

  static String buildCsvReport({
    required String namaMapel,
    required String kelas,
    required List<PengumpulanModel> submissions,
  }) {
    final buffer = StringBuffer();
    buffer.writeln('Rekap Nilai - $namaMapel ($kelas)');
    buffer.writeln('Siswa,Tugas,Status,Nilai,Waktu Kumpul');
    for (final s in submissions) {
      final siswa = s.namaSiswa.replaceAll(',', ' ');
      final tugas = s.judulTugas.replaceAll(',', ' ');
      final status = s.isGraded ? 'Dinilai' : 'Menunggu Nilai';
      final nilai = s.nilai ?? '-';
      final waktu = s.waktuKumpul.replaceAll(',', ' ');
      buffer.writeln('$siswa,$tugas,$status,$nilai,$waktu');
    }
    return buffer.toString().trim();
  }
}

/// Tab Rekap Nilai & Grafik Progres per Mata Pelajaran untuk Guru dan Siswa.
class SubjectGradeRecapTab extends StatelessWidget {
  final String namaMapel;
  final String kelas;
  final bool isSiswa;
  final List<TaskModel> subjectTasks;
  final List<PengumpulanModel> submissions;
  final int totalStudents;

  const SubjectGradeRecapTab({
    super.key,
    required this.namaMapel,
    required this.kelas,
    required this.isSiswa,
    required this.subjectTasks,
    required this.submissions,
    required this.totalStudents,
  });

  @override
  Widget build(BuildContext context) {
    if (subjectTasks.isEmpty) {
      return const SingleChildScrollView(
        padding: EdgeInsets.all(24),
        child: AppEmptyState(
          icon: Icons.bar_chart_rounded,
          title: 'Belum Ada Data Nilai',
          subtitle:
              'Rekap nilai dan progres akan muncul otomatis setelah ada tugas di mata pelajaran ini.',
        ),
      );
    }

    final gradedSubmissions = submissions.where((s) => s.isGraded).toList();
    final avg = GradeRecapCalculator.averageScore(
      gradedSubmissions.map((s) => s.nilai),
    );

    final taskIds = subjectTasks.map((t) => t.id).whereType<String>().toSet();
    final relevantSubmissions = submissions
        .where((s) => taskIds.contains(s.tugasId))
        .toList();

    final completedRatio = isSiswa
        ? GradeRecapCalculator.completionRate(
            relevantSubmissions.map((s) => s.tugasId).toSet().length,
            subjectTasks.length,
          )
        : GradeRecapCalculator.completionRate(
            relevantSubmissions.length,
            subjectTasks.length * (totalStudents > 0 ? totalStudents : 1),
          );
    final completedPercent = (completedRatio * 100).round();

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 48),
      children: [
        // Kartu Ringkasan Progres & Rata-rata Nilai
        NeoCard(
          accentColor: AppPalette.oceanBright,
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isSiswa ? 'Rapor Mini Saya' : 'Ringkasan Nilai Kelas',
                    style: GoogleFonts.outfit(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (!isSiswa && relevantSubmissions.isNotEmpty)
                    TextButton.icon(
                      onPressed: () {
                        final csv = GradeRecapCalculator.buildCsvReport(
                          namaMapel: namaMapel,
                          kelas: kelas,
                          submissions: relevantSubmissions,
                        );
                        Clipboard.setData(ClipboardData(text: csv));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: const Text(
                              'Rekap nilai (CSV) disalin ke clipboard',
                            ),
                            backgroundColor: AppColors.statusSelesai,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      icon: const Icon(Icons.copy_all_rounded, size: 16),
                      label: const Text('Salin CSV'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primary,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _buildMetricTile(
                      label: 'Rata-rata',
                      value: GradeRecapCalculator.formatAverage(avg),
                      color: AppPalette.emerald,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildMetricTile(
                      label: 'Ketuntasan',
                      value: '$completedPercent%',
                      color: AppPalette.oceanBright,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildMetricTile(
                      label: 'Dinilai',
                      value: '${gradedSubmissions.length}',
                      color: AppPalette.amber,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isSiswa
                        ? 'Progres Pengumpulan Tugas'
                        : 'Partisipasi Pengumpulan Kelas',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    '$completedPercent%',
                    style: GoogleFonts.outfit(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: completedRatio,
                  minHeight: 8,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.14),
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        _buildGradeBarChart(relevantSubmissions),
        const SizedBox(height: 18),
        Text(
          isSiswa ? 'Rincian Nilai per Tugas' : 'Progres per Tugas',
          style: GoogleFonts.outfit(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        ...subjectTasks.map((task) {
          final taskSubs = relevantSubmissions
              .where((s) => s.tugasId == task.id)
              .toList();
          if (isSiswa) {
            final mySub = taskSubs.isNotEmpty ? taskSubs.first : null;
            return _buildStudentTaskGradeRow(task, mySub);
          }
          return _buildTeacherTaskGradeRow(task, taskSubs);
        }),
      ],
    );
  }

  Widget _buildGradeBarChart(List<PengumpulanModel> relevantSubmissions) {
    final entries = <({String label, double? score})>[];
    for (final task in subjectTasks.take(6)) {
      final taskSubs = relevantSubmissions
          .where((s) => s.tugasId == task.id)
          .toList();
      final score = isSiswa
          ? (taskSubs.isNotEmpty
              ? GradeRecapCalculator.parseNumericScore(taskSubs.first.nilai)
              : null)
          : GradeRecapCalculator.averageScore(
              taskSubs.where((s) => s.isGraded).map((s) => s.nilai),
            );
      entries.add((label: task.title, score: score));
    }

    final hasAnyScore = entries.any((e) => e.score != null);
    if (!hasAnyScore) return const SizedBox.shrink();

    return NeoCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.bar_chart_rounded,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Text(
                isSiswa
                    ? 'Grafik Nilai per Tugas'
                    : 'Grafik Rata-rata Nilai Kelas',
                style: GoogleFonts.outfit(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 148,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: entries.map((entry) {
                final score = (entry.score ?? 0).clamp(0.0, 100.0);
                final barGradient = entry.score == null
                    ? null
                    : (score >= 75
                        ? AppPalette.emeraldGradient
                        : (score >= 60
                            ? AppPalette.amberGradient
                            : AppPalette.roseGradient));

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          entry.score == null
                              ? '-'
                              : GradeRecapCalculator.formatAverage(entry.score),
                          style: GoogleFonts.outfit(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TweenAnimationBuilder<double>(
                          tween: Tween<double>(end: score / 100.0),
                          duration: const Duration(milliseconds: 600),
                          curve: Curves.easeOutCubic,
                          builder: (context, ratio, _) {
                            final barHeight =
                                entry.score == null ? 6.0 : (ratio * 84).clamp(8.0, 84.0);
                            return Container(
                              width: 24,
                              height: barHeight,
                              decoration: BoxDecoration(
                                gradient: barGradient,
                                color: barGradient == null
                                    ? AppColors.border
                                    : null,
                                borderRadius: BorderRadius.circular(8),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 8),
                        Text(
                          entry.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricTile({
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: GoogleFonts.outfit(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStudentTaskGradeRow(TaskModel task, PengumpulanModel? sub) {
    final isGraded = sub?.isGraded ?? false;
    final hasSubmitted = sub != null;
    final statusColor = isGraded
        ? AppPalette.emerald
        : (hasSubmitted ? AppPalette.amber : AppPalette.rose);
    final statusLabel = isGraded
        ? 'Nilai: ${sub!.nilai}'
        : (hasSubmitted ? 'Menunggu Nilai' : 'Belum Kumpul');

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: NeoCard(
        accentColor: statusColor,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    sub?.catatanGuru?.isNotEmpty == true
                        ? 'Catatan: ${sub!.catatanGuru}'
                        : 'Tenggat: ${task.deadline}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                statusLabel,
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: statusColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTeacherTaskGradeRow(
    TaskModel task,
    List<PengumpulanModel> taskSubs,
  ) {
    final taskAvg = GradeRecapCalculator.averageScore(
      taskSubs.where((s) => s.isGraded).map((s) => s.nilai),
    );
    final ratio = GradeRecapCalculator.completionRate(
      taskSubs.length,
      totalStudents > 0 ? totalStudents : 1,
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: NeoCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    task.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Rata-rata: ${GradeRecapCalculator.formatAverage(taskAvg)}',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 7,
                backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                valueColor: AlwaysStoppedAnimation<Color>(AppPalette.emerald),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${taskSubs.length} dari $totalStudents siswa mengumpulkan (${taskSubs.where((s) => s.isGraded).length} dinilai)',
              style: GoogleFonts.inter(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
