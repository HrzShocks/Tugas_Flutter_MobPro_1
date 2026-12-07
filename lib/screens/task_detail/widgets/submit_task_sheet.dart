import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../models/pengumpulan_model.dart';
import '../../../models/task_model.dart';
import '../../../services/auth_service.dart';
import '../../../services/notification_service.dart';
import '../../../services/submission_service.dart';
import '../../../utils/app_colors.dart';
import '../../../widgets/custom_text_field.dart';
import '../../../widgets/primary_button.dart';

class SubmitTaskResult {
  final String link;
  final String waktuKumpul;

  const SubmitTaskResult({
    required this.link,
    required this.waktuKumpul,
  });
}

class SubmitTaskSheet extends StatefulWidget {
  final TaskModel task;
  final String? initialLink;
  final String? initialNote;
  final String Function() formatNow;

  const SubmitTaskSheet({
    super.key,
    required this.task,
    this.initialLink,
    this.initialNote,
    required this.formatNow,
  });

  @override
  State<SubmitTaskSheet> createState() => _SubmitTaskSheetState();
}

class _SubmitTaskSheetState extends State<SubmitTaskSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _linkController;
  late final TextEditingController _noteController;
  bool _isSubmitting = false;

  bool get _isEditing =>
      widget.initialLink != null && widget.initialLink!.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _linkController = TextEditingController(
      text: widget.initialLink ?? widget.task.submissionLink ?? '',
    );
    _noteController = TextEditingController(text: widget.initialNote ?? '');
  }

  @override
  void dispose() {
    _linkController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;

    final currentUser = FirebaseAuth.instance.currentUser;
    final taskId = widget.task.id;
    if (currentUser == null || taskId == null || taskId.isEmpty) return;

    setState(() => _isSubmitting = true);

    try {
      final userProfile = await AuthService().getCurrentUserProfile();
      final namaSiswa =
          (userProfile != null && userProfile.namaLengkap.isNotEmpty)
              ? userProfile.namaLengkap
              : (currentUser.displayName ?? 'Siswa');

      final link = _linkController.text.trim();
      final waktuKumpul = widget.formatNow();
      final submission = PengumpulanModel(
        id: SubmissionService().buildDocId(taskId, currentUser.uid),
        tugasId: taskId,
        judulTugas: widget.task.title,
        mapelId: widget.task.subjectCode ?? '',
        namaMapel: widget.task.subject,
        kelas: widget.task.className,
        guruId: widget.task.teacherId ?? '',
        siswaId: currentUser.uid,
        namaSiswa: namaSiswa,
        emailSiswa: currentUser.email ?? '',
        tautanTugas: link,
        catatanSiswa: _noteController.text.trim(),
        waktuKumpul: waktuKumpul,
        status: 'Dikumpulkan',
      );

      await SubmissionService().kumpulkanTugas(submission);

      // Kirim notifikasi ke guru pemilik tugas (non-blocking)
      try {
        await NotificationService().kirimNotifikasiPengumpulan(
          guruId: widget.task.teacherId ?? '',
          siswaId: currentUser.uid,
          namaSiswa: namaSiswa,
          judulTugas: widget.task.title,
          namaMapel: widget.task.subject,
          taskId: taskId,
        );
      } catch (_) {}

      if (!mounted) return;
      Navigator.pop(
        context,
        SubmitTaskResult(link: link, waktuKumpul: waktuKumpul),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengumpulkan tugas: $e'),
          backgroundColor: AppColors.statusBelum,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isEditing ? 'Perbarui Pengumpulan' : 'Unggah Tugas',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Masukkan tautan (link) Google Drive, GitHub, atau dokumen hasil tugas Anda.',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                CustomTextField(
                  controller: _linkController,
                  label: 'Tautan Tugas',
                  hint: 'https://drive.google.com/...',
                  icon: Icons.link,
                  validator: (value) {
                    final raw = value?.trim() ?? '';
                    if (raw.isEmpty) return 'Tautan tugas tidak boleh kosong';
                    final uri = Uri.tryParse(raw);
                    final isHttp = uri != null &&
                        (uri.scheme == 'http' || uri.scheme == 'https') &&
                        uri.host.isNotEmpty;
                    if (!isHttp) {
                      return 'Gunakan tautan valid yang diawali https:// atau http://';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _noteController,
                  label: 'Catatan untuk Guru (Opsional)',
                  hint: 'Contoh: Tugas sudah lengkap beserta lampiran',
                  icon: Icons.notes,
                ),
                const SizedBox(height: 24),
                PrimaryButton(
                  text: _isEditing ? 'SIMPAN PERUBAHAN' : 'KUMPULKAN TUGAS',
                  isLoading: _isSubmitting,
                  loadingText: 'MENGIRIM...',
                  onPressed: _handleSubmit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
