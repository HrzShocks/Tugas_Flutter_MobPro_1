import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/pengumpulan_model.dart';
import '../../models/task_model.dart';
import '../../services/auth_service.dart';
import '../../services/submission_service.dart';
import '../../services/task_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/status_helpers.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/status_badge.dart';
import '../task_form/task_form_screen.dart';
import 'widgets/task_discussion_sheet.dart';
import 'widgets/task_submissions_sheet.dart';

class TaskDetailScreen extends StatefulWidget {
  final TaskModel task;
  final String role;

  const TaskDetailScreen({super.key, required this.task, required this.role});

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  late TaskModel _task;

  bool get _isSiswa => widget.role.toLowerCase() == 'siswa';

  @override
  void initState() {
    super.initState();
    _task = widget.task;
  }

  String _formatNow() {
    final now = DateTime.now();
    final hour = now.hour.toString().padLeft(2, '0');
    final minute = now.minute.toString().padLeft(2, '0');
    return '${TaskModel.formatIndonesianDate(now)}, $hour:$minute WIB';
  }

  Future<void> _refreshTask() async {
    final taskId = _task.id;
    if (taskId == null || taskId.isEmpty) return;
    final fresh = await TaskService().getTaskById(taskId);
    if (fresh != null && mounted) {
      setState(() => _task = fresh);
    }
  }

  Future<void> _confirmDeleteTask() async {
    final taskId = _task.id;
    if (taskId == null || taskId.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Hapus Tugas?',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        content: Text(
          'Tugas "${_task.title}" akan dihapus secara permanen dari mata pelajaran ${_task.subject}. Tindakan ini tidak dapat dibatalkan.',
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

    try {
      await TaskService().hapusTugas(taskId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Tugas "${_task.title}" berhasil dihapus'),
          backgroundColor: AppColors.statusSelesai,
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus tugas: $e'),
          backgroundColor: AppColors.statusBelum,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showSubmitDialog({
    String? initialLink,
    String? initialNote,
  }) {
    final linkController =
        TextEditingController(text: initialLink ?? _task.submissionLink);
    final noteController = TextEditingController(text: initialNote ?? '');
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (modalContext, setSheetState) {
          return Container(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(modalContext).viewInsets.bottom,
            ),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Unggah Tugas',
                    style: GoogleFonts.outfit(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Masukkan tautan (link) Google Drive, GitHub, atau dokumen hasil tugas Anda.',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  CustomTextField(
                    controller: linkController,
                    label: 'Tautan Tugas',
                    hint: 'https://drive.google.com/...',
                    icon: Icons.link_rounded,
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    controller: noteController,
                    label: 'Catatan untuk Guru (Opsional)',
                    hint: 'Contoh: Tugas sudah lengkap beserta lampiran',
                    icon: Icons.notes_rounded,
                  ),
                  const SizedBox(height: 28),
                  PrimaryButton(
                    text: isSubmitting ? 'MENGIRIM...' : 'KUMPULKAN TUGAS',
                    onPressed: () async {
                      if (isSubmitting) return;
                      final link = linkController.text.trim();
                      if (link.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content:
                                const Text('Tautan tugas tidak boleh kosong'),
                            backgroundColor: AppColors.statusBelum,
                          ),
                        );
                        return;
                      }

                      final currentUser = FirebaseAuth.instance.currentUser;
                      final taskId = _task.id;
                      if (currentUser == null || taskId == null) return;

                      setSheetState(() => isSubmitting = true);

                      try {
                        final userProfile =
                            await AuthService().getCurrentUserProfile();
                        final namaSiswa = (userProfile != null &&
                                userProfile.namaLengkap.isNotEmpty)
                            ? userProfile.namaLengkap
                            : (currentUser.displayName ?? 'Siswa');

                        final waktuKumpul = _formatNow();
                        final submission = PengumpulanModel(
                          id: SubmissionService()
                              .buildDocId(taskId, currentUser.uid),
                          tugasId: taskId,
                          judulTugas: _task.title,
                          mapelId: _task.subjectCode ?? '',
                          namaMapel: _task.subject,
                          kelas: _task.className,
                          guruId: _task.teacherId ?? '',
                          siswaId: currentUser.uid,
                          namaSiswa: namaSiswa,
                          emailSiswa: currentUser.email ?? '',
                          tautanTugas: link,
                          catatanSiswa: noteController.text.trim(),
                          waktuKumpul: waktuKumpul,
                          status: 'Dikumpulkan',
                        );

                        await SubmissionService().kumpulkanTugas(submission);

                        if (sheetContext.mounted) {
                          Navigator.pop(sheetContext);
                        }
                        if (!mounted) return;
                        setState(() {
                          _task.status = 'Selesai';
                          _task.submissionLink = link;
                          _task.submittedDate = waktuKumpul;
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: const Text('Tugas berhasil dikumpulkan!'),
                            backgroundColor: AppColors.statusSelesai,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      } catch (e) {
                        if (modalContext.mounted) {
                          setSheetState(() => isSubmitting = false);
                        }
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Gagal mengumpulkan tugas: $e'),
                            backgroundColor: AppColors.statusBelum,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ).whenComplete(() {
      linkController.dispose();
      noteController.dispose();
    });
  }

  void _showSubmissionsSheet() {
    final taskId = _task.id ?? '';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TaskSubmissionsSheet(taskId: taskId),
    );
  }

  void _showDiscussionSheet() {
    final taskId = _task.id ?? '';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TaskDiscussionSheet(
        taskId: taskId,
        role: widget.role,
        formatNow: _formatNow,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final taskId = _task.id ?? '';

    return StreamBuilder<PengumpulanModel?>(
      stream: (_isSiswa && taskId.isNotEmpty && currentUid.isNotEmpty)
          ? SubmissionService().watchSubmissionForStudent(taskId, currentUid)
          : Stream.value(null),
      builder: (context, subSnap) {
        final submission = subSnap.data;
        final hasSubmitted = submission != null;

        final effectiveStatus =
            hasSubmitted ? 'Selesai' : (_isSiswa ? 'Belum Dikerjakan' : _task.status);
        final effectiveLink = submission?.tautanTugas;
        final effectiveSubmittedDate = submission?.waktuKumpul;
        final effectiveNote = submission?.catatanSiswa ?? '';
        final effectiveGrade = submission?.nilai;
        final effectiveFeedback = submission?.catatanGuru;

        final statusColor = StatusHelpers.getStatusColor(effectiveStatus);
        final priorityColor = StatusHelpers.getPriorityColor(_task.priority);
        final displayStatus = StatusHelpers.getDisplayStatus(
          widget.role,
          effectiveStatus,
          effectiveGrade,
        );

        return Scaffold(
          appBar: AppBar(
            title: const Text('Detail Tugas'),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              if (!_isSiswa && taskId.isNotEmpty)
                IconButton(
                  tooltip: 'Hapus Tugas',
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.statusBelum,
                  ),
                  onPressed: _confirmDeleteTask,
                ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StatusBadge(text: displayStatus, color: statusColor),
                const SizedBox(height: 16),
                Text(
                  _task.title,
                  style: GoogleFonts.outfit(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${_task.subject} • ${_task.className}',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 24),

                // Info Card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      _buildInfoRow(
                        Icons.person_outline_rounded,
                        'Guru',
                        _task.teacher,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Divider(color: AppColors.divider, height: 1),
                      ),
                      _buildInfoRow(
                        Icons.event_note_rounded,
                        'Diberikan',
                        _task.givenDate,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Divider(color: AppColors.divider, height: 1),
                      ),
                      _buildInfoRow(
                        Icons.event_available_rounded,
                        'Tenggat Waktu',
                        _task.deadline,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Divider(color: AppColors.divider, height: 1),
                      ),
                      _buildInfoRow(
                        Icons.flag_outlined,
                        'Prioritas',
                        _task.priority,
                        valueColor: priorityColor,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 32),
                Text(
                  'Deskripsi Tugas',
                  style: GoogleFonts.outfit(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _task.description,
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    height: 1.6,
                    color: AppColors.textSecondary,
                  ),
                ),

                const SizedBox(height: 24),

                // Discussion Box Real-Time
                StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: TaskService().watchDiscussion(taskId),
                  builder: (context, chatSnap) {
                    final chatCount = chatSnap.data?.docs.length ?? 0;

                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.forum_outlined,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Ruang Diskusi',
                                  style: GoogleFonts.inter(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  chatCount == 0
                                      ? 'Belum ada diskusi'
                                      : '$chatCount Pesan diskusi',
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: _showDiscussionSheet,
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              textStyle: GoogleFonts.inter(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            child: const Text('Buka'),
                          ),
                        ],
                      ),
                    );
                  },
                ),

                const SizedBox(height: 32),

                if (_isSiswa) ...[
                  if (!hasSubmitted)
                    PrimaryButton(
                      text: 'UNGGAH TUGAS',
                      onPressed: () => _showSubmitDialog(),
                    )
                  else
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.statusSelesai.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color:
                              AppColors.statusSelesai.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.check_circle_rounded,
                                color: AppColors.statusSelesai,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'TUGAS SUDAH DIKUMPULKAN',
                                style: GoogleFonts.outfit(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.statusSelesai,
                                ),
                              ),
                            ],
                          ),
                          if (effectiveLink != null &&
                              effectiveLink.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            Text(
                              'Tautan Tugas:',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            SelectableText(
                              effectiveLink,
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                color: AppColors.primary,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                            if (effectiveSubmittedDate != null &&
                                effectiveSubmittedDate.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Text(
                                'Waktu Pengumpulan:',
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                effectiveSubmittedDate,
                                style: GoogleFonts.inter(
                                  fontSize: 14,
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                          if (effectiveGrade == null) ...[
                            const SizedBox(height: 16),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton(
                                onPressed: () => _showSubmitDialog(
                                  initialLink: effectiveLink,
                                  initialNote: effectiveNote,
                                ),
                                style: OutlinedButton.styleFrom(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 12),
                                  side: BorderSide(color: AppColors.primary),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: Text(
                                  'EDIT PENGUMPULAN',
                                  style: GoogleFonts.outfit(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ),
                          ] else ...[
                            const SizedBox(height: 24),
                            const Divider(),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryLight,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Text(
                                    effectiveGrade,
                                    style: GoogleFonts.outfit(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Nilai Akhir',
                                        style: GoogleFonts.outfit(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      if (effectiveFeedback != null &&
                                          effectiveFeedback.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          '"$effectiveFeedback"',
                                          style: GoogleFonts.inter(
                                            fontSize: 13,
                                            fontStyle: FontStyle.italic,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                ] else ...[
                  // Tombol Aksi Guru: Edit Tugas & Lihat Hasil Pengumpulan Siswa
                  StreamBuilder<List<PengumpulanModel>>(
                    stream: SubmissionService().watchSubmissionsByTask(taskId),
                    builder: (context, countSnap) {
                      final totalSub = countSnap.data?.length ?? 0;

                      return Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 56,
                              child: OutlinedButton(
                                onPressed: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          TaskFormScreen(taskToEdit: _task),
                                    ),
                                  );
                                  await _refreshTask();
                                },
                                style: OutlinedButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  side: BorderSide(
                                    color: AppColors.primary,
                                    width: 2,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                child: Text(
                                  'EDIT TUGAS',
                                  style: GoogleFonts.outfit(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: SizedBox(
                              height: 56,
                              child: PrimaryButton(
                                text: 'PENGUMPULAN ($totalSub)',
                                onPressed: _showSubmissionsSheet,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoRow(
    IconData icon,
    String label,
    String value, {
    Color? valueColor,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 18, color: AppColors.primary),
        ),
        const SizedBox(width: 16),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 14,
            color: AppColors.textSecondary,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: valueColor ?? AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
