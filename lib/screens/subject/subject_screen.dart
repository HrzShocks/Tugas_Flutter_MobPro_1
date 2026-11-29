import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/task_model.dart';
import '../../services/mapel_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/neo_card.dart';
import '../subject_detail/subject_detail_screen.dart';
import '../subject_form/subject_form_screen.dart';

class SubjectScreen extends StatefulWidget {
  final String role;
  const SubjectScreen({super.key, required this.role});

  @override
  State<SubjectScreen> createState() => _SubjectScreenState();
}

class _SubjectScreenState extends State<SubjectScreen> {
  final _joinCodeController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  String _searchQuery = '';
  List<SubjectModel> _currentSubjects = [];

  @override
  void dispose() {
    _joinCodeController.dispose();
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

  void _showJoinClassDialog() {
    _joinCodeController.clear();
    bool isJoining = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              title: Text(
                'Gabung Kelas Baru',
                style: GoogleFonts.outfit(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              content: Form(
                key: _formKey,
                child: CustomTextField(
                  controller: _joinCodeController,
                  label: 'Kode Kelas',
                  hint: 'Contoh: x7qz9b',
                  icon: Icons.vpn_key_rounded,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Kode kelas tidak boleh kosong';
                    }
                    return null;
                  },
                ),
              ),
              actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              actions: [
                TextButton(
                  onPressed:
                      isJoining ? null : () => Navigator.pop(dialogContext),
                  child: Text(
                    'BATAL',
                    style: GoogleFonts.outfit(
                      fontWeight: FontWeight.bold,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                ElevatedButton(
                  onPressed: isJoining
                      ? null
                      : () async {
                          if (!_formKey.currentState!.validate()) return;

                          final code =
                              _joinCodeController.text.trim().toLowerCase();
                          final currentUid =
                              FirebaseAuth.instance.currentUser?.uid;

                          if (currentUid == null) {
                            _showSnackBar(
                              'Sesi login habis, silakan masuk ulang.',
                              AppColors.statusBelum,
                            );
                            return;
                          }

                          final alreadyJoined = _currentSubjects.any(
                            (s) => s.code.toLowerCase() == code,
                          );

                          if (alreadyJoined) {
                            Navigator.pop(dialogContext);
                            _showSnackBar(
                              'Anda sudah bergabung di kelas dengan kode "$code"',
                              AppColors.statusBelum,
                            );
                            return;
                          }

                          setDialogState(() => isJoining = true);

                          try {
                            final joinedMapel =
                                await MapelService().gabungKelas(
                              kodeKelas: code,
                              siswaId: currentUid,
                            );

                            if (!mounted) return;
                            Navigator.pop(dialogContext);
                            _showSnackBar(
                              'Berhasil bergabung ke kelas "${joinedMapel.namaMapel}"',
                              AppColors.statusSelesai,
                            );
                          } catch (e) {
                            if (!mounted) return;
                            setDialogState(() => isJoining = false);
                            _showSnackBar(
                              e.toString().replaceAll('Exception: ', ''),
                              AppColors.statusBelum,
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                  ),
                  child: Text(
                    isJoining ? 'MEMPROSES...' : 'GABUNG',
                    style: GoogleFonts.outfit(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSiswa = widget.role.toLowerCase() == 'siswa';
    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';

    final Stream<QuerySnapshot> subjectStream = isSiswa
        ? FirebaseFirestore.instance
            .collection('mata_pelajaran')
            .where('siswa_ids', arrayContains: currentUid)
            .snapshots()
        : FirebaseFirestore.instance
            .collection('mata_pelajaran')
            .where('guru_id', isEqualTo: currentUid)
            .snapshots();

    return Scaffold(
      appBar: AppBar(title: const Text('Mata Pelajaran')),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 100.0),
        child: FloatingActionButton.extended(
          onPressed: () async {
            if (isSiswa) {
              _showJoinClassDialog();
            } else {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const SubjectFormScreen(),
                ),
              );
            }
          },
          backgroundColor: AppColors.primary,
          elevation: 4,
          icon: Icon(
            isSiswa ? Icons.vpn_key_rounded : Icons.add_rounded,
            color: Colors.white,
          ),
          label: Text(
            isSiswa ? 'GABUNG KELAS' : 'TAMBAH MATA PELAJARAN',
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.2),
                ),
              ),
              child: TextField(
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                  });
                },
                style: GoogleFonts.inter(color: AppColors.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Cari mata pelajaran, kelas, kode...',
                  hintStyle: GoogleFonts.inter(color: AppColors.textSecondary),
                  border: InputBorder.none,
                  icon: Icon(Icons.search_rounded, color: AppColors.primary),
                ),
              ),
            ),
          ),

          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: subjectStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Gagal memuat mata pelajaran: ${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(color: AppColors.textSecondary),
                    ),
                  );
                }

                final docs = snapshot.data?.docs ?? [];
                _currentSubjects = docs
                    .map((doc) => SubjectModel.fromFirestore(
                        doc.data() as Map<String, dynamic>, doc.id))
                    .toList();

                final filteredSubjects = _currentSubjects.where((s) {
                  if (_searchQuery.isEmpty) return true;
                  final query = _searchQuery.toLowerCase();
                  return s.name.toLowerCase().contains(query) ||
                      s.code.toLowerCase().contains(query) ||
                      s.className.toLowerCase().contains(query);
                }).toList();

                if (filteredSubjects.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Text(
                        _searchQuery.isNotEmpty
                            ? 'Tidak ada mata pelajaran ditemukan'
                            : (isSiswa
                                ? 'Belum ada mata pelajaran.\nTekan GABUNG KELAS dan masukkan kode dari guru.'
                                : 'Belum ada mata pelajaran.\nTekan TAMBAH MATA PELAJARAN untuk membuat kelas.'),
                        textAlign: TextAlign.center,
                        style:
                            GoogleFonts.inter(color: AppColors.textSecondary),
                      ),
                    ),
                  );
                }

                return StreamBuilder<QuerySnapshot>(
                  stream: isSiswa
                      ? Stream<QuerySnapshot>.empty()
                      : FirebaseFirestore.instance
                          .collection('tugas')
                          .where('guru_id', isEqualTo: currentUid)
                          .snapshots(),
                  builder: (context, taskSnapshot) {
                    final allTeacherTasks = taskSnapshot.data?.docs ?? [];

                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 120),
                      itemCount: filteredSubjects.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 16),
                      itemBuilder: (context, index) {
                        final subject = filteredSubjects[index];
                        final taskCount = allTeacherTasks.where((doc) {
                          final data = doc.data() as Map<String, dynamic>;
                          return (data['mapel_id'] ?? data['subjectCode']) ==
                              subject.code;
                        }).length;

                        return GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => SubjectDetailScreen(
                                  subject: subject,
                                  role: widget.role,
                                ),
                              ),
                            );
                          },
                          child: NeoCard(
                            padding: const EdgeInsets.all(20),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.class_rounded,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        subject.name,
                                        style: GoogleFonts.outfit(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.person_rounded,
                                            size: 14,
                                            color: AppColors.textSecondary,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            isSiswa
                                                ? 'Guru: ${subject.teacher}'
                                                : '$taskCount Tugas',
                                            style: GoogleFonts.inter(
                                              fontSize: 14,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (!isSiswa) ...[
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.vpn_key_rounded,
                                              size: 14,
                                              color: AppColors.primary,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Kode Mapel: ${subject.code}',
                                              style: GoogleFonts.inter(
                                                fontSize: 13,
                                                fontWeight: FontWeight.bold,
                                                color: AppColors.primary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.meeting_room_rounded,
                                            size: 14,
                                            color: AppColors.primary,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            'Kelas: ${subject.className}',
                                            style: GoogleFonts.inter(
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (!isSiswa) ...[
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.school_rounded,
                                              size: 14,
                                              color: AppColors.textSecondary,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Jurusan: ${subject.major}',
                                              style: GoogleFonts.inter(
                                                fontSize: 13,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: AppColors.border,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}