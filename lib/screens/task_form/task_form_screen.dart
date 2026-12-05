import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/mapel_model.dart';
import '../../models/task_model.dart';
import '../../services/auth_service.dart';
import '../../services/mapel_service.dart';
import '../../services/notification_service.dart';
import '../../services/task_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_palette.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/neo_card.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/responsive_container.dart';

class TaskFormScreen extends StatefulWidget {
  final TaskModel? taskToEdit;

  const TaskFormScreen({super.key, this.taskToEdit});

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _deadlineController = TextEditingController();

  String? _selectedSubjectCode;
  List<MapelModel> _teacherSubjects = [];
  String _selectedPriority = 'Tinggi';
  bool _isLoading = false;

  final List<String> _priorityList = ['Tinggi', 'Sedang', 'Rendah'];

  @override
  void initState() {
    super.initState();
    if (widget.taskToEdit != null) {
      _titleController.text = widget.taskToEdit!.title;
      _descriptionController.text = widget.taskToEdit!.description;
      _deadlineController.text = widget.taskToEdit!.deadline;
      _selectedSubjectCode = widget.taskToEdit!.subjectCode;
      _selectedPriority = widget.taskToEdit!.priority;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _deadlineController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    return "${date.day.toString().padLeft(2, '0')} ${_getMonthName(date.month)} ${date.year}";
  }

  Future<void> _selectDate(BuildContext context) async {
    final isDark = AppColors.background.computeLuminance() < 0.5;
    final now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(2101),
      builder: (context, child) {
        if (!isDark) {
          return Theme(
            data: ThemeData.light(useMaterial3: true).copyWith(
              colorScheme: ColorScheme.light(
                primary: AppColors.primary,
                onPrimary: Colors.white,
                surface: AppColors.surface,
                onSurface: AppColors.textPrimary,
              ),
            ),
            child: child!,
          );
        }

        return Theme(
          data: ThemeData.dark(useMaterial3: true).copyWith(
            colorScheme: ColorScheme.dark(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              surface: AppColors.surface,
              surfaceContainerHigh: AppColors.surface,
              onSurface: AppColors.textPrimary,
              onSurfaceVariant: AppColors.textSecondary,
              outlineVariant: AppColors.border,
            ),
            datePickerTheme: DatePickerThemeData(
              backgroundColor: AppColors.surface,
              surfaceTintColor: Colors.transparent,
              headerBackgroundColor: AppColors.background,
              headerForegroundColor: AppColors.textPrimary,
              dayForegroundColor: WidgetStatePropertyAll(AppColors.textPrimary),
              yearForegroundColor: WidgetStatePropertyAll(AppColors.textPrimary),
              weekdayStyle: TextStyle(color: AppColors.textLight),
              dividerColor: AppColors.border,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _deadlineController.text = _formatDate(picked);
      });
    }
  }

  String _getMonthName(int month) {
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
    return months[month - 1];
  }

  void _showSnackBar(String message, Color backgroundColor) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.inter(fontWeight: FontWeight.w500),
        ),
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  Future<void> _handleSave() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    if (_selectedSubjectCode == null) {
      _showSnackBar(
        'Silakan pilih mata pelajaran terlebih dahulu',
        AppColors.statusBelum,
      );
      return;
    }

    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      _showSnackBar(
        'Sesi login habis, silakan masuk kembali.',
        AppColors.statusBelum,
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final selectedMapel = _teacherSubjects.firstWhere(
        (s) => s.kodeMapel == _selectedSubjectCode,
      );

      final userProfile = await AuthService().getCurrentUserProfile();
      final teacherName = userProfile?.namaLengkap ??
          (selectedMapel.namaGuru.isNotEmpty
              ? selectedMapel.namaGuru
              : (currentUser.displayName ?? 'Guru'));

      final taskService = TaskService();

      if (widget.taskToEdit != null && widget.taskToEdit!.id != null) {
        // Update tugas yang sudah ada melalui TaskService
        await taskService.updateTugas(
          taskId: widget.taskToEdit!.id!,
          kodeMapel: selectedMapel.kodeMapel,
          namaMapel: selectedMapel.namaMapel,
          kelas: selectedMapel.kelas,
          judul: _titleController.text.trim(),
          deskripsi: _descriptionController.text.trim(),
          deadline: _deadlineController.text.trim(),
          prioritas: _selectedPriority,
        );
      } else {
        // Tambah tugas baru melalui TaskService
        final newTask = TaskModel(
          subjectCode: selectedMapel.kodeMapel,
          teacherId: currentUser.uid,
          title: _titleController.text.trim(),
          subject: selectedMapel.namaMapel,
          className: selectedMapel.kelas,
          teacher: teacherName,
          description: _descriptionController.text.trim(),
          givenDate: _formatDate(DateTime.now()),
          deadline: _deadlineController.text.trim(),
          status: 'Belum Dikerjakan',
          priority: _selectedPriority,
        );

        final newTaskId = await taskService.tambahTugas(newTask);

        // Kirim notifikasi tugas baru ke seluruh siswa di kelas (non-blocking)
        try {
          await NotificationService().kirimNotifikasiTugasBaru(
            siswaIds: selectedMapel.siswaIds,
            guruId: currentUser.uid,
            namaGuru: teacherName,
            judulTugas: newTask.title,
            namaMapel: selectedMapel.namaMapel,
            taskId: newTaskId,
          );
        } catch (_) {}
      }

      if (!mounted) return;
      _showSnackBar('Data tugas berhasil disimpan', AppColors.statusSelesai);
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      _showSnackBar(
        'Gagal menyimpan tugas: ${e.toString().replaceAll('Exception: ', '')}',
        AppColors.statusBelum,
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(widget.taskToEdit != null ? 'Edit Tugas' : 'Tambah Tugas'),
        leading: IconButton(
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: AppPalette.buildAuroraBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(24),
            child: ResponsiveContainer(
              maxWidth: 640,
              child: NeoCard(
                padding: const EdgeInsets.all(22),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
              CustomTextField(
                controller: _titleController,
                label: 'Judul Tugas',
                hint: 'Contoh: Praktikum Gerak Lurus',
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Judul tugas tidak boleh kosong';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Dropdown Mata Pelajaran dari Firestore milik Guru yang login
              Text(
                'Mata Pelajaran',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              StreamBuilder<List<MapelModel>>(
                stream: MapelService().getMapelGuru(currentUid),
                builder: (context, snapshot) {
                  _teacherSubjects = snapshot.data ?? [];

                  // Pastikan value dropdown valid agar tidak error saat data belum selesai dimuat
                  final hasValidSelection = _teacherSubjects
                      .any((s) => s.kodeMapel == _selectedSubjectCode);
                  final currentDropdownValue =
                      hasValidSelection ? _selectedSubjectCode : null;

                  return Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: currentDropdownValue,
                        hint: Text(
                          snapshot.connectionState == ConnectionState.waiting
                              ? 'Memuat mata pelajaran...'
                              : (_teacherSubjects.isEmpty
                                  ? 'Belum ada kelas (buat di menu Pelajaran)'
                                  : 'Pilih Mata Pelajaran'),
                          style: GoogleFonts.inter(
                              color: AppColors.textLight, fontSize: 15),
                        ),
                        icon: Icon(Icons.keyboard_arrow_down_rounded,
                            color: AppColors.textSecondary),
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                        ),
                        items: _teacherSubjects.map((subject) {
                          return DropdownMenuItem(
                            value: subject.kodeMapel,
                            child: Text(
                              '${subject.namaMapel} - ${subject.kelas}',
                              style: GoogleFonts.inter(
                                  fontSize: 15, color: AppColors.textPrimary),
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          setState(() {
                            _selectedSubjectCode = val;
                          });
                        },
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),

              // Custom Text Area for Description
              Text(
                'Deskripsi',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descriptionController,
                maxLines: 4,
                style: GoogleFonts.inter(
                    fontSize: 15, color: AppColors.textPrimary),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Deskripsi tidak boleh kosong';
                  }
                  return null;
                },
                decoration: InputDecoration(
                  hintText: 'Tulis detail deskripsi tugas...',
                  hintStyle: GoogleFonts.inter(
                      color: AppColors.textLight, fontSize: 15),
                  filled: true,
                  fillColor: AppColors.surface,
                  contentPadding: const EdgeInsets.all(16),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide:
                        BorderSide(color: AppColors.primary, width: 1.5),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide:
                        BorderSide(color: AppColors.statusBelum, width: 1.5),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide:
                        BorderSide(color: AppColors.statusBelum, width: 1.5),
                  ),
                  errorStyle: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppColors.statusBelum,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              _buildDropdown(
                'Prioritas',
                _selectedPriority,
                _priorityList,
                (val) => setState(() => _selectedPriority = val!),
              ),
              const SizedBox(height: 20),

              // Date picker field
              GestureDetector(
                onTap: () => _selectDate(context),
                child: AbsorbPointer(
                  child: CustomTextField(
                    controller: _deadlineController,
                    label: 'Tenggat Waktu',
                    hint: 'Pilih Tanggal',
                    icon: Icons.calendar_today_rounded,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Tenggat waktu tidak boleh kosong';
                      }
                      return null;
                    },
                  ),
                ),
              ),

              const SizedBox(height: 32),
              PrimaryButton(
                text: widget.taskToEdit != null
                    ? 'SIMPAN PERUBAHAN'
                    : 'SIMPAN TUGAS',
                icon: Icons.save_rounded,
                isLoading: _isLoading,
                loadingText: 'MENYIMPAN...',
                onPressed: _handleSave,
              ),
            ],
          ),
        ),
      ),
    ),
  ),
),
      ),
    );
  }

  Widget _buildDropdown(
    String label,
    String value,
    List<String> items,
    void Function(String?) onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: value,
              icon: Icon(Icons.keyboard_arrow_down_rounded,
                  color: AppColors.textSecondary),
              items: items.map((item) {
                return DropdownMenuItem<String>(
                  value: item,
                  child: Text(item,
                      style: GoogleFonts.inter(
                          fontSize: 15, color: AppColors.textPrimary)),
                );
              }).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}