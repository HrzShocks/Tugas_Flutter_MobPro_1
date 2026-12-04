import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/task_model.dart';
import '../../services/auth_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/status_helpers.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/status_badge.dart';
import '../task_form/task_form_screen.dart';

class TaskDetailScreen extends StatefulWidget {
  final TaskModel task;
  final String role;

  const TaskDetailScreen({super.key, required this.task, required this.role});

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  bool get _isSiswa => widget.role.toLowerCase() == 'siswa';

  String _formatNow() {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember'
    ];
    final now = DateTime.now();
    final hour = now.hour.toString().padLeft(2, '0');
    final minute = now.minute.toString().padLeft(2, '0');
    return '${now.day.toString().padLeft(2, '0')} ${months[now.month - 1]} ${now.year}, $hour:$minute WIB';
  }

  void _showSubmitDialog({
    String? initialLink,
    String? initialNote,
  }) {
    final linkController =
        TextEditingController(text: initialLink ?? widget.task.submissionLink);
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
                      final taskId = widget.task.id;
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
                        final docId = '${taskId}_${currentUser.uid}';

                        await FirebaseFirestore.instance
                            .collection('pengumpulan_tugas')
                            .doc(docId)
                            .set({
                          'tugas_id': taskId,
                          'judul_tugas': widget.task.title,
                          'mapel_id': widget.task.subjectCode,
                          'nama_mapel': widget.task.subject,
                          'kelas': widget.task.className,
                          'guru_id': widget.task.teacherId,
                          'siswa_id': currentUser.uid,
                          'nama_siswa': namaSiswa,
                          'email_siswa': currentUser.email ?? '',
                          'tautan_tugas': link,
                          'catatan_siswa': noteController.text.trim(),
                          'waktu_kumpul': waktuKumpul,
                          'status': 'Dikumpulkan',
                          'submitted_at': FieldValue.serverTimestamp(),
                        }, SetOptions(merge: true));

                        if (sheetContext.mounted) {
                          Navigator.pop(sheetContext);
                        }
                        if (!mounted) return;
                        setState(() {
                          widget.task.status = 'Selesai';
                          widget.task.submissionLink = link;
                          widget.task.submittedDate = waktuKumpul;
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
    final taskId = widget.task.id ?? '';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.75,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (context, scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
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
                    child: StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('pengumpulan_tugas')
                          .where('tugas_id', isEqualTo: taskId)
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
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                'Belum ada siswa yang mengumpulkan tugas ini.',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.inter(
                                    color: AppColors.textSecondary),
                              ),
                            ),
                          );
                        }

                        return ListView.separated(
                          controller: scrollController,
                          padding: const EdgeInsets.all(24),
                          itemCount: docs.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 16),
                          itemBuilder: (context, index) {
                            final doc = docs[index];
                            final data = doc.data() as Map<String, dynamic>;
                            final namaSiswa =
                                data['nama_siswa']?.toString() ?? 'Siswa';
                            final tautan =
                                data['tautan_tugas']?.toString() ?? '-';
                            final catatanSiswa =
                                data['catatan_siswa']?.toString() ?? '';
                            final waktuKumpul =
                                data['waktu_kumpul']?.toString() ?? '';
                            final nilai = data['nilai']?.toString();
                            final catatanGuru =
                                data['catatan_guru']?.toString() ?? '';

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
                                        child: Icon(Icons.person_rounded,
                                            size: 20, color: AppColors.primary),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              namaSiswa,
                                              style: GoogleFonts.outfit(
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                                color: AppColors.textPrimary,
                                              ),
                                            ),
                                            if (waktuKumpul.isNotEmpty)
                                              Text(
                                                waktuKumpul,
                                                style: GoogleFonts.inter(
                                                  fontSize: 12,
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: nilai != null
                                              ? AppColors.statusSelesai
                                                  .withValues(alpha: 0.15)
                                              : AppColors.primary
                                                  .withValues(alpha: 0.15),
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          nilai != null
                                              ? 'Nilai: $nilai'
                                              : 'Belum Dinilai',
                                          style: GoogleFonts.inter(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: nilai != null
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
                                            decoration:
                                                TextDecoration.underline,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        icon: Icon(Icons.copy_rounded,
                                            size: 18, color: AppColors.primary),
                                        tooltip: 'Salin Link',
                                        onPressed: () {
                                          Clipboard.setData(
                                              ClipboardData(text: tautan));
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: const Text(
                                                  'Tautan tugas disalin'),
                                              backgroundColor:
                                                  AppColors.statusSelesai,
                                              behavior:
                                                  SnackBarBehavior.floating,
                                            ),
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                  if (catatanSiswa.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      'Catatan Siswa: "$catatanSiswa"',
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
                                      onPressed: () => _showGradeDialog(
                                        submissionDocId: doc.id,
                                        namaSiswa: namaSiswa,
                                        currentGrade: nilai ?? '',
                                        currentFeedback: catatanGuru,
                                      ),
                                      icon: const Icon(Icons.grade_rounded,
                                          size: 18, color: Colors.white),
                                      label: Text(
                                        nilai != null
                                            ? 'UBAH NILAI'
                                            : 'BERI NILAI',
                                        style: GoogleFonts.outfit(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.primary,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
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
      },
    );
  }

  void _showGradeDialog({
    required String submissionDocId,
    required String namaSiswa,
    required String currentGrade,
    required String currentFeedback,
  }) {
    final gradeController = TextEditingController(text: currentGrade);
    final feedbackController = TextEditingController(text: currentFeedback);
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (modalContext, setDialogState) {
          return AlertDialog(
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            title: Text(
              'Penilaian - $namaSiswa',
              style: GoogleFonts.outfit(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CustomTextField(
                  controller: gradeController,
                  label: 'Nilai (0 - 100)',
                  hint: 'Contoh: 95',
                  icon: Icons.score_rounded,
                  keyboardType: TextInputType.number,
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
                        final nilaiText = gradeController.text.trim();
                        if (nilaiText.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text('Nilai tidak boleh kosong'),
                              backgroundColor: AppColors.statusBelum,
                            ),
                          );
                          return;
                        }

                        setDialogState(() => isSaving = true);
                        try {
                          await FirebaseFirestore.instance
                              .collection('pengumpulan_tugas')
                              .doc(submissionDocId)
                              .update({
                            'nilai': nilaiText,
                            'catatan_guru': feedbackController.text.trim(),
                            'status': 'Dinilai',
                            'graded_at': FieldValue.serverTimestamp(),
                          });

                          if (dialogContext.mounted) {
                            Navigator.pop(dialogContext);
                          }
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                  'Nilai untuk $namaSiswa berhasil disimpan'),
                              backgroundColor: AppColors.statusSelesai,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        } catch (e) {
                          if (modalContext.mounted) {
                            setDialogState(() => isSaving = false);
                          }
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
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

  void _showDiscussionSheet() {
    final taskId = widget.task.id ?? '';
    final messageController = TextEditingController();
    bool isSending = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) {
          return Container(
            height: MediaQuery.of(context).size.height * 0.72,
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(24)),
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
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Ruang Diskusi',
                        style: GoogleFonts.outfit(
                          fontSize: 20,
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
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('tugas')
                        .doc(taskId)
                        .collection('diskusi')
                        .orderBy('created_at', descending: false)
                        .snapshots(),
                    builder: (context, snapshot) {
                      final docs = snapshot.data?.docs ?? [];
                      if (docs.isEmpty) {
                        return Center(
                          child: Text(
                            'Belum ada pesan diskusi.\nMulai tanyakan sesuatu terkait tugas ini!',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.inter(
                                color: AppColors.textSecondary),
                          ),
                        );
                      }

                      return ListView.separated(
                        padding: const EdgeInsets.all(20),
                        itemCount: docs.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final data =
                              docs[index].data() as Map<String, dynamic>;
                          final sender =
                              data['sender_name']?.toString() ?? 'Pengguna';
                          final senderRole =
                              data['sender_role']?.toString() ?? '';
                          final text = data['message']?.toString() ?? '';
                          final time = data['time']?.toString() ?? '';

                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      sender,
                                      style: GoogleFonts.inter(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    if (senderRole.isNotEmpty)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: AppColors.primary
                                              .withValues(alpha: 0.12),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          senderRole,
                                          style: GoogleFonts.inter(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ),
                                    const Spacer(),
                                    Text(
                                      time,
                                      style: GoogleFonts.inter(
                                        fontSize: 11,
                                        color: AppColors.textLight,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  text,
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    color: AppColors.textSecondary,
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
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: messageController,
                          style: GoogleFonts.inter(color: AppColors.textPrimary),
                          decoration: InputDecoration(
                            hintText: 'Tulis pesan diskusi...',
                            hintStyle: GoogleFonts.inter(
                                color: AppColors.textSecondary),
                            filled: true,
                            fillColor: AppColors.background,
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: AppColors.border),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      IconButton.filled(
                        onPressed: isSending
                            ? null
                            : () async {
                                final msg = messageController.text.trim();
                                final user = FirebaseAuth.instance.currentUser;
                                if (msg.isEmpty ||
                                    user == null ||
                                    taskId.isEmpty) {
                                  return;
                                }

                                setSheetState(() => isSending = true);
                                try {
                                  final profile = await AuthService()
                                      .getCurrentUserProfile();
                                  final senderName = (profile != null &&
                                          profile.namaLengkap.isNotEmpty)
                                      ? profile.namaLengkap
                                      : (user.displayName ?? 'Pengguna');

                                  await FirebaseFirestore.instance
                                      .collection('tugas')
                                      .doc(taskId)
                                      .collection('diskusi')
                                      .add({
                                    'sender_id': user.uid,
                                    'sender_name': senderName,
                                    'sender_role': widget.role,
                                    'message': msg,
                                    'time': _formatNow(),
                                    'created_at': FieldValue.serverTimestamp(),
                                  });

                                  messageController.clear();
                                } finally {
                                  if (context.mounted) {
                                    setSheetState(() => isSending = false);
                                  }
                                }
                              },
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.primary,
                        ),
                        icon: const Icon(Icons.send_rounded,
                            color: Colors.white, size: 20),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ).whenComplete(messageController.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final taskId = widget.task.id ?? '';
    final submissionDocId = '${taskId}_$currentUid';

    return StreamBuilder<DocumentSnapshot>(
      stream: (_isSiswa && taskId.isNotEmpty && currentUid.isNotEmpty)
          ? FirebaseFirestore.instance
              .collection('pengumpulan_tugas')
              .doc(submissionDocId)
              .snapshots()
          : const Stream.empty(),
      builder: (context, subSnap) {
        final subData = subSnap.data?.data() as Map<String, dynamic>?;
        final hasSubmitted = subData != null || widget.task.status == 'Selesai';

        final effectiveStatus =
            hasSubmitted ? 'Selesai' : widget.task.status;
        final effectiveLink =
            subData?['tautan_tugas']?.toString() ?? widget.task.submissionLink;
        final effectiveSubmittedDate =
            subData?['waktu_kumpul']?.toString() ?? widget.task.submittedDate;
        final effectiveNote = subData?['catatan_siswa']?.toString() ?? '';
        final effectiveGrade =
            subData?['nilai']?.toString() ?? widget.task.grade;
        final effectiveFeedback =
            subData?['catatan_guru']?.toString() ?? widget.task.feedback;

        final statusColor = StatusHelpers.getStatusColor(effectiveStatus);
        final priorityColor =
            StatusHelpers.getPriorityColor(widget.task.priority);
        final displayStatus = StatusHelpers.getDisplayStatus(
            widget.role, effectiveStatus, effectiveGrade);

        return Scaffold(
          appBar: AppBar(
            title: const Text('Detail Tugas'),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StatusBadge(text: displayStatus, color: statusColor),
                const SizedBox(height: 16),
                Text(
                  widget.task.title,
                  style: GoogleFonts.outfit(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${widget.task.subject} • ${widget.task.className}',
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
                      _buildInfoRow(Icons.person_outline_rounded, 'Guru',
                          widget.task.teacher),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Divider(color: AppColors.divider, height: 1),
                      ),
                      _buildInfoRow(Icons.event_note_rounded, 'Diberikan',
                          widget.task.givenDate),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Divider(color: AppColors.divider, height: 1),
                      ),
                      _buildInfoRow(Icons.event_available_rounded,
                          'Tenggat Waktu', widget.task.deadline),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Divider(color: AppColors.divider, height: 1),
                      ),
                      _buildInfoRow(Icons.flag_outlined, 'Prioritas',
                          widget.task.priority,
                          valueColor: priorityColor),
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
                  widget.task.description,
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    height: 1.6,
                    color: AppColors.textSecondary,
                  ),
                ),

                const SizedBox(height: 24),

                // Discussion Box Real-Time
                StreamBuilder<QuerySnapshot>(
                  stream: taskId.isEmpty
                      ? const Stream.empty()
                      : FirebaseFirestore.instance
                          .collection('tugas')
                          .doc(taskId)
                          .collection('diskusi')
                          .snapshots(),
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
                            child: Icon(Icons.forum_outlined,
                                color: AppColors.primary),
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
                                AppColors.statusSelesai.withValues(alpha: 0.3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.check_circle_rounded,
                                  color: AppColors.statusSelesai, size: 20),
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
                          if (effectiveLink != null) ...[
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
                            if (effectiveSubmittedDate != null) ...[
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
                  StreamBuilder<QuerySnapshot>(
                    stream: taskId.isEmpty
                        ? const Stream.empty()
                        : FirebaseFirestore.instance
                            .collection('pengumpulan_tugas')
                            .where('tugas_id', isEqualTo: taskId)
                            .snapshots(),
                    builder: (context, countSnap) {
                      final totalSub = countSnap.data?.docs.length ?? 0;

                      return Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 56,
                              child: OutlinedButton(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => TaskFormScreen(
                                          taskToEdit: widget.task),
                                    ),
                                  ).then((_) {
                                    setState(() {});
                                  });
                                },
                                style: OutlinedButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  side: BorderSide(
                                      color: AppColors.primary, width: 2),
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

  Widget _buildInfoRow(IconData icon, String label, String value,
      {Color? valueColor}) {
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