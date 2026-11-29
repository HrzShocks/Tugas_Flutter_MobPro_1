import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/mapel_model.dart';
import '../../services/auth_service.dart';
import '../../services/mapel_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/primary_button.dart';

class SubjectFormScreen extends StatefulWidget {
  const SubjectFormScreen({super.key});

  @override
  State<SubjectFormScreen> createState() => _SubjectFormScreenState();
}

class _SubjectFormScreenState extends State<SubjectFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  final _nameController = TextEditingController();
  final _classController = TextEditingController();
  final _majorController = TextEditingController();
  final _teacherController = TextEditingController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadTeacherProfile();
  }

  Future<void> _loadTeacherProfile() async {
    final userProfile = await AuthService().getCurrentUserProfile();
    if (!mounted) return;
    setState(() {
      _teacherController.text = userProfile?.namaLengkap ??
          FirebaseAuth.instance.currentUser?.displayName ??
          '';
    });
  }

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    _classController.dispose();
    _majorController.dispose();
    _teacherController.dispose();
    super.dispose();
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

    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      _showSnackBar(
          'Sesi login habis, silakan masuk kembali.', AppColors.statusBelum);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final mapelBaru = MapelModel(
        kodeMapel: _codeController.text.trim().toLowerCase(),
        namaMapel: _nameController.text.trim(),
        kelas: _classController.text.trim(),
        jurusan: _majorController.text.trim(),
        guruId: currentUser.uid,
        namaGuru: _teacherController.text.trim(),
      );

      await MapelService().tambahMataPelajaran(mapelBaru);

      if (!mounted) return;
      _showSnackBar(
          'Mata pelajaran berhasil disimpan', AppColors.statusSelesai);
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      _showSnackBar(
        e.toString().replaceAll('Exception: ', ''),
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tambah Mata Pelajaran'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CustomTextField(
                controller: _codeController,
                label: 'Kode Mata Pelajaran',
                hint: 'Contoh: x7qz9b',
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Kode mata pelajaran tidak boleh kosong';
                  }
                  if (value.trim().contains(' ')) {
                    return 'Kode tidak boleh mengandung spasi';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              CustomTextField(
                controller: _nameController,
                label: 'Nama Mata Pelajaran',
                hint: 'Contoh: Fisika',
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nama mata pelajaran tidak boleh kosong';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              CustomTextField(
                controller: _classController,
                label: 'Kelas',
                hint: 'Contoh: X Bahasa 1, Kelas Pagi',
                icon: Icons.class_outlined,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nama kelas tidak boleh kosong';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              CustomTextField(
                controller: _majorController,
                label: 'Jurusan',
                hint: 'Contoh: MIPA',
                icon: Icons.school_outlined,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Jurusan tidak boleh kosong';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              CustomTextField(
                controller: _teacherController,
                label: 'Nama Guru',
                hint: 'Memuat nama guru...',
                icon: Icons.person_outline_rounded,
                readOnly: true,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nama guru tidak boleh kosong';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 40),
              PrimaryButton(
                text: _isLoading ? 'MENYIMPAN...' : 'SIMPAN MATA KULIAH',
                onPressed: _handleSave,
              ),
            ],
          ),
        ),
      ),
    );
  }
}