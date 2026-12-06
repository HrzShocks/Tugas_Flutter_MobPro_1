import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../helpers/url_helper.dart';
import '../../../models/pengumpulan_model.dart';
import '../../../services/notification_service.dart';
import '../../../services/submission_service.dart';
import '../../../services/task_service.dart';
import '../../../utils/app_colors.dart';
import '../../../widgets/custom_text_field.dart';

class GradeValidator {
  static String? validate(String? value) {
    final raw = (value ?? '').trim().replaceAll(',', '.');
    if (raw.isEmpty) {
      return 'Nilai tidak boleh kosong';
    }
    final parsed = double.tryParse(raw);
    if (parsed == null || parsed.isNaN || parsed.isInfinite) {
      return 'Masukkan angka yang valid (0 - 100)';
    }
    if (parsed < 0 || parsed > 100) {
      return 'Nilai harus antara 0 sampai 100';
    }
    return null;
  }

  static String normalize(String value) {
    final raw = value.trim().replaceAll(',', '.');
    final parsed = double.tryParse(raw);
    if (parsed == null) return value.trim();
    if (parsed == parsed.roundToDouble()) {
      return parsed.toInt().toString();
    }
    return parsed.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  }
}

class TaskSubmissionsSheet extends StatelessWidget {
  final String taskId;

  const TaskSubmissionsSheet({
    super.key,
    required this.taskId,
  });

  void _showGradeDialog(BuildContext rootContext, PengumpulanModel submission) {
    final formKey = GlobalKey<FormState>();
    final gradeController = TextEditingController(text: submission.nilai ?? '');
    final feedbackController =
        TextEditingController(text: submission.catatanGuru ?? '');
    final hasExistingGrade =
        submission.nilai != null && submission.nilai!.trim().isNotEmpty;
    bool isSaving = false;

    showDialog(
      context: rootContext,
      builder: (dialogContext) => StatefulBuilder(
        builder: (modalContext, setDialogState) {
          return AlertDialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            title: Text(
              'Penilaian - ${submission.namaSiswa}',
              style: GoogleFonts.outfit(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            content: Form(
              key: formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (hasExistingGrade) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.statusProses.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.edit_note_rounded,
                            size: 16,
                            color: AppColors.statusProses,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'Mengubah nilai sebelumnya: ${submission.nilai}',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.statusProses,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  CustomTextField(
                    controller: gradeController,
                    label: 'Nilai (0 - 100)',
                    hint: 'Contoh: 95',
                    icon: Icons.score_rounded,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                    ],
                    validator: GradeValidator.validate,
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    controller: feedbackController,
                    label: 'Feedback / Catatan Guru',
                    hint: 'Contoh: Pengerjaan sangat rapi dan tepat waktu',
                    icon: Icons.comment_outlined,
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed:
                    isSaving ? null : () => Navigator.pop(dialogContext),
                child: Text(
                  'BATAL',
                  style: GoogleFonts.outfit(
                    fontWeight: FontWeight.bold,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              ElevatedButton(
                onPressed: isSaving
                    ? null
                    : () async {
                        if (!(formKey.currentState?.validate() ?? false)) {
                          return;
                        }
                        final nilaiText =
                            GradeValidator.normalize(gradeController.text);

                        final docId = submission.id;
                        if (docId == null || docId.isEmpty) return;

                        setDialogState(() => isSaving = true);
                        try {
                          await SubmissionService().beriNilai(
                            submissionId: docId,
                            nilai: nilaiText,
                            catatanGuru: feedbackController.text.trim(),
                          );

                          // Kirim notifikasi nilai ke siswa (non-blocking)
                          try {
                            final guruId =
                                FirebaseAuth.instance.currentUser?.uid ?? '';
                            await NotificationService().kirimNotifikasiPenilaian(
                              siswaId: submission.siswaId,
                              guruId: guruId,
                              judulTugas: submission.judulTugas.isNotEmpty
                                  ? submission.judulTugas
                                  : 'Tugas',
                              nilai: nilaiText,
                              taskId: submission.tugasId,
                            );
                          } catch (_) {}

                          bool autoCompleted = false;
                          try {
                            autoCompleted =
                                await TaskService().checkAndAutoCompleteTask(
                              submission.tugasId.isNotEmpty
                                  ? submission.tugasId
                                  : taskId,
                            );
                          } catch (_) {}

                          if (dialogContext.mounted) {
                            Navigator.pop(dialogContext);
                          }
                          if (!rootContext.mounted) return;
                          ScaffoldMessenger.of(rootContext).showSnackBar(
                            SnackBar(
                              content: Text(
                                autoCompleted
                                    ? 'Nilai disimpan & tugas otomatis ditandai selesai!'
                                    : 'Nilai untuk ${submission.namaSiswa} berhasil disimpan',
                              ),
                              backgroundColor: AppColors.statusSelesai,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        } catch (e) {
                          if (modalContext.mounted) {
                            setDialogState(() => isSaving = false);
                          }
                          if (!rootContext.mounted) return;
                          ScaffoldMessenger.of(rootContext).showSnackBar(
                            SnackBar(
                              content: Text('Gagal menyimpan nilai: $e'),
                              backgroundColor: AppColors.statusBelum,
                            ),
                          );
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  isSaving ? 'MENYIMPAN...' : 'SIMPAN NILAI',
                  style: GoogleFonts.outfit(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ).whenComplete(() {
      gradeController.dispose();
      feedbackController.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Hasil Tugas Siswa',
                      style: GoogleFonts.outfit(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              Divider(color: AppColors.divider, height: 1),
              Expanded(
                child: StreamBuilder<List<PengumpulanModel>>(
                  stream: SubmissionService().watchSubmissionsByTask(taskId),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final submissions = snapshot.data ?? [];
                    if (submissions.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'Belum ada siswa yang mengumpulkan tugas ini.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.inter(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      );
                    }

                    return ListView.separated(
                      controller: scrollController,
                      padding: const EdgeInsets.all(24),
                      itemCount: submissions.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 16),
                      itemBuilder: (context, index) {
                        final sub = submissions[index];
                        final tautan = sub.tautanTugas.isNotEmpty
                            ? sub.tautanTugas
                            : '-';
                        final catatanGuru = sub.catatanGuru ?? '';

                        return Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 18,
                                    backgroundColor: AppColors.primaryLight,
                                    child: Icon(
                                      Icons.person_rounded,
                                      size: 20,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          sub.namaSiswa,
                                          style: GoogleFonts.outfit(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        if (sub.waktuKumpul.isNotEmpty)
                                          Text(
                                            sub.waktuKumpul,
                                            style: GoogleFonts.inter(
                                              fontSize: 12,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: sub.isGraded
                                          ? AppColors.statusSelesai
                                              .withValues(alpha: 0.15)
                                          : AppColors.primary
                                              .withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      sub.isGraded
                                          ? 'Nilai: ${sub.nilai}'
                                          : 'Belum Dinilai',
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: sub.isGraded
                                            ? AppColors.statusSelesai
                                            : AppColors.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Tautan Jawaban:',
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Expanded(
                                    child: SelectableText(
                                      tautan,
                                      style: GoogleFonts.inter(
                                        fontSize: 13,
                                        color: AppColors.primary,
                                        decoration: TextDecoration.underline,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: Icon(
                                      Icons.open_in_new_rounded,
                                      size: 18,
                                      color: AppColors.primary,
                                    ),
                                    tooltip: 'Buka Tautan',
                                    onPressed: sub.tautanTugas.isEmpty
                                        ? null
                                        : () => UrlHelper.openExternalLink(
                                              context,
                                              tautan,
                                            ),
                                  ),
                                  IconButton(
                                    icon: Icon(
                                      Icons.copy_rounded,
                                      size: 18,
                                      color: AppColors.primary,
                                    ),
                                    tooltip: 'Salin Link',
                                    onPressed: () {
                                      Clipboard.setData(
                                        ClipboardData(text: tautan),
                                      );
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: const Text(
                                            'Tautan tugas disalin',
                                          ),
                                          backgroundColor:
                                              AppColors.statusSelesai,
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                              if (sub.catatanSiswa.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  'Catatan Siswa: "${sub.catatanSiswa}"',
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    fontStyle: FontStyle.italic,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                              if (catatanGuru.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  'Feedback Guru: "$catatanGuru"',
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: () =>
                                      _showGradeDialog(context, sub),
                                  icon: const Icon(
                                    Icons.grade_rounded,
                                    size: 18,
                                    color: Colors.white,
                                  ),
                                  label: Text(
                                    sub.isGraded ? 'UBAH NILAI' : 'BERI NILAI',
                                    style: GoogleFonts.outfit(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
