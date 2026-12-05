import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/mapel_model.dart';
import '../../models/task_model.dart';
import '../../services/mapel_service.dart';
import '../../services/task_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_palette.dart';
import '../../widgets/app_empty_state.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/glass_surface.dart';
import '../../widgets/notification_bell_button.dart';
import '../../widgets/responsive_container.dart';
import '../../widgets/shimmer_skeleton.dart';
import '../../widgets/tactile_tap.dart';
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
    Color(0xFF0284C7),
    Color(0xFF059669),
    Color(0xFF0EA5E9),
    Color(0xFFD97706),
    Color(0xFF06B6D4),
    Color(0xFF0369A1),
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
          borderRadius: BorderRadius.circular(12),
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
          builder: (modalContext, setDialogState) {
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
                            if (modalContext.mounted) {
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

  Future<void> _openCreateSubject() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const SubjectFormScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSiswa = widget.role.toLowerCase() == 'siswa';
    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final isDark = AppPalette.isDark;

    final Stream<List<MapelModel>> subjectStream = isSiswa
        ? MapelService().getMapelSiswa(currentUid)
        : MapelService().getMapelGuru(currentUid);

    return Scaffold(
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 100.0),
        child: Container(
          decoration: BoxDecoration(
            gradient: isSiswa
                ? AppPalette.cyanGradient
                : AppPalette.buttonGradient,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.34),
              width: 1.1,
            ),
            boxShadow: AppPalette.glowShadow(
              isSiswa ? AppPalette.cyan : AppPalette.oceanBright,
            ),
          ),
          child: FloatingActionButton.extended(
            heroTag: 'fab_subject_action',
            onPressed: () {
              if (isSiswa) {
                _showJoinClassDialog();
              } else {
                _openCreateSubject();
              }
            },
            backgroundColor: Colors.transparent,
            elevation: 0,
            highlightElevation: 0,
            icon: Icon(
              isSiswa ? Icons.vpn_key_rounded : Icons.add_rounded,
              color: Colors.white,
            ),
            label: Text(
              isSiswa ? 'GABUNG KELAS' : 'TAMBAH MAPEL',
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
      body: AppPalette.buildAuroraBackground(
        child: SafeArea(
          bottom: false,
          child: ResponsiveContainer(
            maxWidth: 760,
            child: Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Mata Pelajaran',
                              style: GoogleFonts.outfit(
                                fontSize: 28,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.5,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isSiswa
                                  ? 'Daftar kelas yang kamu ikuti'
                                  : 'Kelola seluruh kelas & kode akses',
                              style: GoogleFonts.inter(
                                fontSize: 13.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      NotificationBellButton(role: widget.role),
                    ],
                  ),
                ),

                // Frosted Glass Search Bar
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  child: GlassSurface(
                    useBlur: true,
                    borderRadius: 20,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 2,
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
                        icon: Icon(Icons.search_rounded,
                            color: AppColors.primary),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                tooltip: 'Hapus pencarian',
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
                  child: StreamBuilder<List<MapelModel>>(
                    stream: subjectStream,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const ShimmerListPlaceholder(itemCount: 4);
                      }

                      if (snapshot.hasError) {
                        return const SingleChildScrollView(
                          padding: EdgeInsets.fromLTRB(24, 24, 24, 120),
                          child: AppEmptyState(
                            icon: Icons.cloud_off_rounded,
                            title: 'Gagal Memuat Pelajaran',
                            subtitle:
                                'Periksa koneksi internet Anda lalu coba buka ulang halaman ini.',
                            iconGradient: AppPalette.roseGradient,
                            glowColor: AppPalette.rose,
                          ),
                        );
                      }

                      _currentSubjects = snapshot.data ?? [];

                      final filteredSubjects = _currentSubjects.where((s) {
                        if (_searchQuery.isEmpty) return true;
                        final query = _searchQuery.toLowerCase();
                        return s.namaMapel.toLowerCase().contains(query) ||
                            s.kodeMapel.toLowerCase().contains(query) ||
                            s.kelas.toLowerCase().contains(query);
                      }).toList();

                      if (filteredSubjects.isEmpty) {
                        final isSearching = _searchQuery.isNotEmpty;
                        return SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(24, 24, 24, 120),
                          child: AppEmptyState(
                            icon: isSearching
                                ? Icons.search_off_rounded
                                : Icons.menu_book_rounded,
                            title: isSearching
                                ? 'Mata Pelajaran Tidak Ditemukan'
                                : 'Belum Ada Mata Pelajaran',
                            subtitle: isSearching
                                ? 'Coba kata kunci pencarian lain atau reset pencarian.'
                                : (isSiswa
                                    ? 'Masukkan kode kelas dari guru untuk mulai bergabung dan melihat tugas.'
                                    : 'Buat kelas pertama Anda agar siswa bisa bergabung menggunakan kode akses.'),
                            actionLabel: isSearching
                                ? 'Reset Pencarian'
                                : (isSiswa ? 'Gabung Kelas' : 'Tambah Mapel'),
                            actionIcon: isSearching
                                ? Icons.refresh_rounded
                                : (isSiswa
                                    ? Icons.vpn_key_rounded
                                    : Icons.add_rounded),
                            iconGradient: isSiswa
                                ? AppPalette.cyanGradient
                                : AppPalette.buttonGradient,
                            glowColor: isSiswa
                                ? AppPalette.cyan
                                : AppPalette.oceanBright,
                            onAction: () {
                              if (isSearching) {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              } else if (isSiswa) {
                                _showJoinClassDialog();
                              } else {
                                _openCreateSubject();
                              }
                            },
                          ),
                        );
                      }

                      return StreamBuilder<List<TaskModel>>(
                        stream: isSiswa
                            ? Stream.value(const <TaskModel>[])
                            : TaskService().watchTasksByGuru(currentUid),
                        builder: (context, taskSnapshot) {
                          final allTeacherTasks = taskSnapshot.data ?? [];

                          return ListView.separated(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(24, 4, 24, 120),
                            itemCount: filteredSubjects.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(height: 16),
                            itemBuilder: (context, index) {
                              final subject = filteredSubjects[index];
                              final accentColor = _cardAccentColors[
                                  index % _cardAccentColors.length];
                              final taskCount = allTeacherTasks
                                  .where(
                                      (t) => t.subjectCode == subject.kodeMapel)
                                  .length;

                              return TactileTap(
                                semanticLabel:
                                    'Mata pelajaran ${subject.namaMapel}',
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
                                child: GlassSurface(
                                  tintColor: accentColor,
                                  borderRadius: 24,
                                  padding: const EdgeInsets.all(18),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            width: 52,
                                            height: 52,
                                            decoration: BoxDecoration(
                                              color: accentColor.withValues(
                                                alpha: isDark ? 0.24 : 0.14,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                              border: Border.all(
                                                color: accentColor.withValues(
                                                    alpha: 0.26),
                                              ),
                                            ),
                                            child: Icon(
                                              Icons.class_rounded,
                                              color: accentColor,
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
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: GoogleFonts.outfit(
                                                    fontSize: 18,
                                                    fontWeight: FontWeight.w700,
                                                    letterSpacing: -0.2,
                                                    color:
                                                        AppColors.textPrimary,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  isSiswa
                                                      ? 'Guru: ${subject.namaGuru}'
                                                      : '${subject.siswaIds.length} Siswa · $taskCount Tugas',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: GoogleFonts.inter(
                                                    fontSize: 13,
                                                    color:
                                                        AppColors.textSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Icon(
                                            Icons.chevron_right_rounded,
                                            color: AppColors.textLight,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 14),
                                      Divider(
                                          color: AppColors.divider, height: 1),
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Wrap(
                                              spacing: 8,
                                              runSpacing: 6,
                                              children: [
                                                _buildMiniChip(
                                                  icon: Icons
                                                      .meeting_room_rounded,
                                                  label: subject.kelas,
                                                  color: accentColor,
                                                ),
                                                if (subject.jurusan.isNotEmpty)
                                                  _buildMiniChip(
                                                    icon: Icons.school_rounded,
                                                    label: subject.jurusan,
                                                    color:
                                                        AppColors.textSecondary,
                                                  ),
                                              ],
                                            ),
                                          ),
                                          if (!isSiswa) ...[
                                            const SizedBox(width: 8),
                                            TactileTap(
                                              semanticLabel:
                                                  'Salin kode ${subject.kodeMapel}',
                                              onTap: () {
                                                HapticFeedback.mediumImpact();
                                                Clipboard.setData(ClipboardData(
                                                    text: subject.kodeMapel));
                                                _showSnackBar(
                                                  'Kode kelas "${subject.kodeMapel}" disalin',
                                                  AppColors.statusSelesai,
                                                );
                                              },
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 11,
                                                        vertical: 7),
                                                decoration: BoxDecoration(
                                                  color: AppColors.primary
                                                      .withValues(
                                                    alpha: isDark ? 0.22 : 0.12,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  border: Border.all(
                                                    color: AppColors.primary
                                                        .withValues(
                                                            alpha: 0.24),
                                                  ),
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Text(
                                                      subject.kodeMapel,
                                                      style: GoogleFonts.outfit(
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: isDark
                                                            ? const Color(
                                                                0xFF7DD3FC)
                                                            : AppColors.primary,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 5),
                                                    Icon(
                                                      Icons.copy_rounded,
                                                      size: 13,
                                                      color: isDark
                                                          ? const Color(
                                                              0xFF7DD3FC)
                                                          : AppColors.primary,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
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
        color: color.withValues(alpha: AppPalette.isDark ? 0.18 : 0.10),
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
