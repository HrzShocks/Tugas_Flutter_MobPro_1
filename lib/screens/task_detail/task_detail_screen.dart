import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../helpers/url_helper.dart';
import '../../models/pengumpulan_model.dart';
import '../../models/task_model.dart';
import '../../services/submission_service.dart';
import '../../services/task_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/status_helpers.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/status_badge.dart';
import '../task_form/task_form_screen.dart';
import 'widgets/submit_task_sheet.dart';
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
  bool _isUpdatingStatus = false;

  bool get _isSiswa => widget.role.toLowerCase() == 'siswa';

  Future<void> _toggleTaskStatus() async {
    final docId = _task.id;
    if (docId == null || docId.isEmpty || _isUpdatingStatus) return;

    final nextStatus =
        _task.status == 'Selesai' ? 'Belum Dikerjakan' : 'Selesai';
    setState(() => _isUpdatingStatus = true);
    try {
      await TaskService().updateStatusTugas(
        taskId: docId,
        status: nextStatus,
      );
      if (!mounted) return;
      setState(() {
        _task.status = nextStatus;
        _isUpdatingStatus = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nextStatus == 'Selesai'
                ? 'Tugas ditandai selesai'
                : 'Tugas dibuka kembali',
          ),
          backgroundColor: AppColors.statusSelesai,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isUpdatingStatus = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memperbarui status tugas: $e'),
          backgroundColor: AppColors.statusBelum,
        ),
      );
    }
  }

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

    final colorScheme = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colorScheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: Text(
          'Hapus Tugas?',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
        content: Text(
          'Tugas "${_task.title}" akan dihapus secara permanen dari mata pelajaran ${_task.subject}. Tindakan ini tidak dapat dibatalkan.',
          style: GoogleFonts.inter(
            fontSize: 14,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('BATAL'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.error,
              foregroundColor: colorScheme.onError,
            ),
            child: const Text('HAPUS'),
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

  Future<void> _showSubmitDialog({
    String? initialLink,
    String? initialNote,
  }) async {
    final scheme = Theme.of(context).colorScheme;
    final result = await showModalBottomSheet<SubmitTaskResult>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: scheme.surfaceContainerLow,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => SubmitTaskSheet(
        task: _task,
        initialLink: initialLink,
        initialNote: initialNote,
        formatNow: _formatNow,
      ),
    );

    if (result == null || !mounted) return;
    setState(() {
      _task.status = 'Selesai';
      _task.submissionLink = result.link;
      _task.submittedDate = result.waktuKumpul;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          initialLink != null
              ? 'Pengumpulan tugas berhasil diperbarui!'
              : 'Tugas berhasil dikumpulkan!',
        ),
        backgroundColor: AppColors.statusSelesai,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _confirmCancelSubmission(String submissionId) async {
    final colorScheme = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colorScheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: Text(
          'Batalkan Pengumpulan?',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
        content: Text(
          'Pengumpulan tugas "${_task.title}" akan dihapus dan status kembali menjadi Belum Dikerjakan. Anda tetap bisa mengunggah ulang sebelum tenggat waktu.',
          style: GoogleFonts.inter(
            fontSize: 14,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('TIDAK'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.error,
              foregroundColor: colorScheme.onError,
            ),
            child: const Text('BATALKAN'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await SubmissionService().batalkanPengumpulan(submissionId);
      if (!mounted) return;
      setState(() {
        _task.status = 'Belum Dikerjakan';
        _task.submissionLink = null;
        _task.submittedDate = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Pengumpulan tugas berhasil dibatalkan'),
          backgroundColor: AppColors.statusProses,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membatalkan pengumpulan: $e'),
          backgroundColor: AppColors.statusBelum,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showSubmissionsSheet() {
    final taskId = _task.id ?? '';
    final guruId = FirebaseAuth.instance.currentUser?.uid ?? _task.teacherId;
    final scheme = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: scheme.surfaceContainerLow,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => TaskSubmissionsSheet(taskId: taskId, guruId: guruId),
    );
  }

  void _showDiscussionSheet() {
    final taskId = _task.id ?? '';
    final scheme = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: scheme.surfaceContainerLow,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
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
        final displayStatus = StatusHelpers.getDisplayStatus(
          widget.role,
          effectiveStatus,
          effectiveGrade,
        );

        return Scaffold(
          appBar: AppBar(
            title: const Text('Detail Tugas'),
            leading: IconButton(
              tooltip: 'Kembali',
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              if (!_isSiswa && taskId.isNotEmpty)
                IconButton(
                  tooltip: 'Hapus Tugas',
                  icon: Icon(
                    Icons.delete_outline,
                    color: Theme.of(context).colorScheme.error,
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
                Card(
                  elevation: 0,
                  margin: EdgeInsets.zero,
                  color: Theme.of(context).colorScheme.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        _buildInfoRow(
                          Icons.person_outline,
                          'Guru',
                          _task.teacher,
                        ),
                        const Divider(height: 24),
                        _buildInfoRow(
                          Icons.event_note_outlined,
                          'Diberikan',
                          _task.givenDate,
                        ),
                        const Divider(height: 24),
                        _buildInfoRow(
                          Icons.event_available_outlined,
                          'Tenggat Waktu',
                          _task.deadline,
                        ),
                      ],
                    ),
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

                    return Card(
                      elevation: 0,
                      margin: EdgeInsets.zero,
                      color: Theme.of(context).colorScheme.surfaceContainerLow,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .primaryContainer,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.forum_outlined,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onPrimaryContainer,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Ruang Diskusi',
                                    style: GoogleFonts.inter(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w600,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    chatCount == 0
                                        ? 'Belum ada diskusi'
                                        : '$chatCount Pesan diskusi',
                                    style: GoogleFonts.inter(
                                      fontSize: 13,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            FilledButton.tonal(
                              onPressed: _showDiscussionSheet,
                              child: const Text('Buka'),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 32),

                if (_isSiswa) ...[
                  if (!hasSubmitted &&
                      (_task.status == 'Selesai' ||
                          _task.status == 'Selesai (Terlambat)'))
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.statusBelum.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.statusBelum.withValues(alpha: 0.28),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.lock_outline,
                            color: AppColors.statusBelum,
                            size: 22,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Tugas Ditutup oleh Guru',
                                  style: GoogleFonts.outfit(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.statusBelum,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Pengumpulan untuk tugas ini sudah ditutup. Hubungi guru jika perlu membuka kembali.',
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (!hasSubmitted)
                    PrimaryButton(
                      text: 'UNGGAH TUGAS',
                      onPressed: () => _showSubmitDialog(),
                    )
                  else
                    Card(
                      elevation: 0,
                      margin: EdgeInsets.zero,
                      color: AppColors.statusSelesai.withValues(alpha: 0.08),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(
                          color:
                              AppColors.statusSelesai.withValues(alpha: 0.28),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.check_circle_outline,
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
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Expanded(
                                    child: SelectableText(
                                      effectiveLink,
                                      style: GoogleFonts.inter(
                                        fontSize: 14,
                                        color: AppColors.primary,
                                        decoration: TextDecoration.underline,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  TextButton.icon(
                                    onPressed: () => UrlHelper.openExternalLink(
                                      context,
                                      effectiveLink,
                                    ),
                                    icon: const Icon(
                                      Icons.open_in_new,
                                      size: 16,
                                    ),
                                    label: const Text('Buka'),
                                  ),
                                ],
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
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () => _showSubmitDialog(
                                        initialLink: effectiveLink,
                                        initialNote: effectiveNote,
                                      ),
                                      icon: const Icon(Icons.edit_outlined, size: 18),
                                      label: const Text('EDIT TAUTAN'),
                                    ),
                                  ),
                                  if (submission.id != null &&
                                      submission.id!.isNotEmpty) ...[
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: () =>
                                            _confirmCancelSubmission(
                                          submission.id!,
                                        ),
                                        icon: const Icon(Icons.delete_outline, size: 18),
                                        label: const Text('BATALKAN'),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor:
                                              Theme.of(context).colorScheme.error,
                                          side: BorderSide(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .error,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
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
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primaryContainer,
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Text(
                                      effectiveGrade,
                                      style: GoogleFonts.outfit(
                                        fontSize: 24,
                                        fontWeight: FontWeight.w900,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onPrimaryContainer,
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
                    ),
                ] else ...[
                  // Tombol Aksi Guru: Edit Tugas & Lihat Hasil Pengumpulan Siswa
                  StreamBuilder<List<PengumpulanModel>>(
                    stream: SubmissionService().watchSubmissionsByTask(
                      taskId,
                      guruId: currentUid,
                    ),
                    builder: (context, countSnap) {
                      final totalSub = countSnap.data?.length ?? 0;

                      return Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 52,
                              child: OutlinedButton.icon(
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
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                label: const Text(
                                  'Edit Tugas',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: SizedBox(
                              height: 52,
                              child: FilledButton.icon(
                                onPressed: _showSubmissionsSheet,
                                icon: const Icon(Icons.grading_outlined, size: 18),
                                label: Text(
                                  'Tinjau ($totalSub)',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton.tonalIcon(
                      onPressed: _isUpdatingStatus ? null : _toggleTaskStatus,
                      icon: _isUpdatingStatus
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(
                              _task.status == 'Selesai'
                                  ? Icons.refresh
                                  : Icons.check_circle_outline,
                            ),
                      label: Text(
                        _task.status == 'Selesai'
                            ? 'Buka Kembali Tugas'
                            : 'Tandai Tugas Selesai',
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
            color: Theme.of(context).colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            size: 18,
            color: Theme.of(context).colorScheme.onPrimaryContainer,
          ),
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
