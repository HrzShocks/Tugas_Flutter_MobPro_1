import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/mapel_model.dart';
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
  final _searchController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  String _searchQuery = '';
  List<MapelModel> _currentSubjects = [];

  final List<Color> _cardAccentColors = const [
    Color(0xFF3B82F6),
    Color(0xFF10B981),
    Color(0xFF8B5CF6),
    Color(0xFFF59E0B),
    Color(0xFFEC4899),
    Color(0xFF06B6D4),
  ];

  @override
  void dispose() {
    _joinCodeController.dispose();
    _searchController.dispose();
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
                            (s) => s.kodeMapel.toLowerCase() == code,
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

                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext);
                            }
                            if (!mounted) return;
                            _showSnackBar(
                              'Berhasil bergabung ke kelas "${joinedMapel.namaMapel}"',
                              AppColors.statusSelesai,
                            );
                          } catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() => isJoining = false);
                            }
                            if (!mounted) return;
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
            isSiswa ? 'GABUNG KELAS' : 'TAMBAH MAPEL',
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mata Pelajaran',
                        style: GoogleFonts.outfit(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isSiswa
                            ? 'Daftar kelas yang kamu ikuti'
                            : 'Kelola seluruh kelas & kode akses',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Search Bar Adaptif Dark/Light Mode
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                  style: GoogleFonts.inter(color: AppColors.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'Cari mata pelajaran, kelas, kode...',
                    hintStyle:
                        GoogleFonts.inter(color: AppColors.textSecondary),
                    border: InputBorder.none,
                    icon: Icon(Icons.search_rounded, color: AppColors.primary),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.close_rounded,
                                size: 18, color: AppColors.textSecondary),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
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
                        style:
                            GoogleFonts.inter(color: AppColors.textSecondary),
                      ),
                    );
                  }

                  final docs = snapshot.data?.docs ?? [];
                  _currentSubjects = docs
                      .map((doc) => MapelModel.fromFirestore(
                          doc.data() as Map<String, dynamic>, doc.id))
                      .toList();

                  final filteredSubjects = _currentSubjects.where((s) {
                    if (_searchQuery.isEmpty) return true;
                    final query = _searchQuery.toLowerCase();
                    return s.namaMapel.toLowerCase().contains(query) ||
                        s.kodeMapel.toLowerCase().contains(query) ||
                        s.kelas.toLowerCase().contains(query);
                  }).toList();

                  if (filteredSubjects.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color:
                                    AppColors.primary.withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.menu_book_rounded,
                                size: 40,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _searchQuery.isNotEmpty
                                  ? 'Mata Pelajaran Tidak Ditemukan'
                                  : 'Belum Ada Mata Pelajaran',
                              style: GoogleFonts.outfit(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _searchQuery.isNotEmpty
                                  ? 'Coba kata kunci pencarian lain.'
                                  : (isSiswa
                                      ? 'Tekan tombol GABUNG KELAS di bawah dan masukkan kode dari guru.'
                                      : 'Tekan tombol TAMBAH MAPEL di bawah untuk membuat kelas pertama Anda.'),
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
                        padding: const EdgeInsets.fromLTRB(24, 4, 24, 120),
                        itemCount: filteredSubjects.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 16),
                        itemBuilder: (context, index) {
                          final subject = filteredSubjects[index];
                          final accentColor = _cardAccentColors[
                              index % _cardAccentColors.length];
                          final taskCount = allTeacherTasks.where((doc) {
                            final data = doc.data() as Map<String, dynamic>;
                            return (data['mapel_id'] ??
                                    data['subjectCode']) ==
                                subject.kodeMapel;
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
                              padding: const EdgeInsets.all(18),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 52,
                                        height: 52,
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              accentColor,
                                              accentColor.withValues(
                                                  alpha: 0.78),
                                            ],
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                        child: const Icon(
                                          Icons.class_rounded,
                                          color: Colors.white,
                                          size: 26,
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              subject.namaMapel,
                                              style: GoogleFonts.outfit(
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold,
                                                color: AppColors.textPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              isSiswa
                                                  ? 'Guru: ${subject.namaGuru}'
                                                  : '${subject.siswaIds.length} Siswa • $taskCount Tugas',
                                              style: GoogleFonts.inter(
                                                fontSize: 13,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Icon(
                                        Icons.chevron_right_rounded,
                                        color: AppColors.textSecondary,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  Divider(
                                      color: AppColors.divider, height: 1),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      _buildMiniChip(
                                        icon: Icons.meeting_room_rounded,
                                        label: subject.kelas,
                                        color: accentColor,
                                      ),
                                      if (subject.jurusan.isNotEmpty) ...[
                                        const SizedBox(width: 8),
                                        _buildMiniChip(
                                          icon: Icons.school_rounded,
                                          label: subject.jurusan,
                                          color: AppColors.textSecondary,
                                        ),
                                      ],
                                      const Spacer(),
                                      if (!isSiswa)
                                        InkWell(
                                          onTap: () {
                                            Clipboard.setData(ClipboardData(
                                                text: subject.kodeMapel));
                                            _showSnackBar(
                                              'Kode kelas "${subject.kodeMapel}" disalin',
                                              AppColors.statusSelesai,
                                            );
                                          },
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 10, vertical: 6),
                                            decoration: BoxDecoration(
                                              color: AppColors.primary
                                                  .withValues(alpha: 0.12),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  subject.kodeMapel,
                                                  style: GoogleFonts.outfit(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.bold,
                                                    color: AppColors.primary,
                                                  ),
                                                ),
                                                const SizedBox(width: 4),
                                                Icon(
                                                  Icons.copy_rounded,
                                                  size: 13,
                                                  color: AppColors.primary,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                    ],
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
      ),
    );
  }

  Widget _buildMiniChip({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}