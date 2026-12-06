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
import '../../widgets/neo_card.dart';
import '../../widgets/notification_bell_button.dart';
import '../../widgets/responsive_container.dart';
import '../../widgets/shimmer_skeleton.dart';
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

    final scheme = Theme.of(context).colorScheme;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (modalContext, setDialogState) {
            return AlertDialog(
              backgroundColor: scheme.surfaceContainerHigh,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
              ),
              title: Text(
                'Gabung Kelas Baru',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
              content: Form(
                key: _formKey,
                child: CustomTextField(
                  controller: _joinCodeController,
                  label: 'Kode Kelas',
                  hint: 'Contoh: x7qz9b',
                  icon: Icons.key_outlined,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Kode kelas tidak boleh kosong';
                    }
                    return null;
                  },
                ),
              ),
              actions: [
                TextButton(
                  onPressed:
                      isJoining ? null : () => Navigator.pop(dialogContext),
                  child: const Text('Batal'),
                ),
                FilledButton(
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
                              scheme.error,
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
                              scheme.error,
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
                              scheme.error,
                            );
                          }
                        },
                  child: Text(isJoining ? 'Memproses...' : 'Gabung'),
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

    final Stream<List<MapelModel>> subjectStream = isSiswa
        ? MapelService().getMapelSiswa(currentUid)
        : MapelService().getMapelGuru(currentUid);

    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surface,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_subject_action',
        onPressed: () {
          if (isSiswa) {
            _showJoinClassDialog();
          } else {
            _openCreateSubject();
          }
        },
        icon: Icon(isSiswa ? Icons.key_outlined : Icons.add),
        label: Text(isSiswa ? 'Gabung Kelas' : 'Tambah Mapel'),
      ),
      body: SafeArea(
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
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                              color: scheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isSiswa
                                ? 'Daftar kelas yang kamu ikuti'
                                : 'Kelola seluruh kelas & kode akses',
                            style: GoogleFonts.inter(
                              fontSize: 13.5,
                              color: scheme.onSurfaceVariant,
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

              // Search Bar M3
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                child: SearchBar(
                  controller: _searchController,
                  elevation: const WidgetStatePropertyAll(0),
                  backgroundColor: WidgetStatePropertyAll(
                    scheme.surfaceContainerHigh,
                  ),
                  hintText: 'Cari mata pelajaran, kelas, kode...',
                  leading: const Icon(Icons.search),
                  trailing: _searchQuery.isNotEmpty
                      ? [
                          IconButton(
                            tooltip: 'Hapus pencarian',
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          ),
                        ]
                      : null,
                  onChanged: (value) {
                    setState(() => _searchQuery = value);
                  },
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
                          padding: EdgeInsets.fromLTRB(24, 24, 24, 88),
                          child: AppEmptyState(
                            icon: Icons.cloud_off_outlined,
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
                          physics: const ClampingScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(24, 24, 24, 88),
                          child: AppEmptyState(
                            icon: isSearching
                                ? Icons.search_off
                                : Icons.menu_book_outlined,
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
                                ? Icons.refresh
                                : (isSiswa
                                    ? Icons.key_outlined
                                    : Icons.add),
                            iconGradient: isSiswa
                                ? AppPalette.cyanGradient
                                : AppPalette.buttonGradient,
                            glowColor:
                                isSiswa ? AppPalette.cyan : AppPalette.indigo,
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
                            physics: const ClampingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(24, 4, 24, 88),
                            itemCount: filteredSubjects.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final subject = filteredSubjects[index];
                              final taskCount = allTeacherTasks
                                  .where(
                                      (t) => t.subjectCode == subject.kodeMapel)
                                  .length;

                              return NeoCard(
                                borderRadius: 16,
                                padding: EdgeInsets.zero,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            SubjectDetailScreen(
                                          subject: subject,
                                          role: widget.role,
                                        ),
                                      ),
                                    );
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              width: 48,
                                              height: 48,
                                              decoration: BoxDecoration(
                                                color: scheme.primaryContainer,
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                              ),
                                              child: Icon(
                                                Icons.menu_book_outlined,
                                                color:
                                                    scheme.onPrimaryContainer,
                                                size: 24,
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
                                                    style: GoogleFonts
                                                        .plusJakartaSans(
                                                      fontSize: 17,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: scheme.onSurface,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 3),
                                                  Text(
                                                    isSiswa
                                                        ? 'Guru: ${subject.namaGuru}'
                                                        : '${subject.siswaIds.length} Siswa • $taskCount Tugas',
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: GoogleFonts.inter(
                                                      fontSize: 13,
                                                      color: scheme
                                                          .onSurfaceVariant,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Icon(
                                              Icons.chevron_right,
                                              color: scheme.onSurfaceVariant,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        const Divider(height: 1),
                                        const SizedBox(height: 10),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Wrap(
                                                spacing: 8,
                                                runSpacing: 6,
                                                children: [
                                                  _buildMiniChip(
                                                    context,
                                                    icon: Icons
                                                        .meeting_room_outlined,
                                                    label: subject.kelas,
                                                  ),
                                                  if (subject
                                                      .jurusan.isNotEmpty)
                                                    _buildMiniChip(
                                                      context,
                                                      icon:
                                                          Icons.school_outlined,
                                                      label: subject.jurusan,
                                                    ),
                                                ],
                                              ),
                                            ),
                                            if (!isSiswa) ...[
                                              const SizedBox(width: 8),
                                              ActionChip(
                                                avatar: Icon(
                                                  Icons.content_copy,
                                                  size: 16,
                                                  color: scheme.primary,
                                                ),
                                                label: Text(
                                                  subject.kodeMapel,
                                                  style: GoogleFonts.inter(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w700,
                                                    color: scheme.primary,
                                                  ),
                                                ),
                                                onPressed: () {
                                                  HapticFeedback.mediumImpact();
                                                  Clipboard.setData(
                                                    ClipboardData(
                                                        text:
                                                            subject.kodeMapel),
                                                  );
                                                  _showSnackBar(
                                                    'Kode kelas "${subject.kodeMapel}" disalin',
                                                    AppColors.statusSelesai,
                                                  );
                                                },
                                              ),
                                            ],
                                          ],
                                        ),
                                      ],
                                    ),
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
    );
  }

  Widget _buildMiniChip(
    BuildContext context, {
    required IconData icon,
    required String label,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: scheme.onSecondaryContainer),
          const SizedBox(width: 5),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: scheme.onSecondaryContainer,
            ),
          ),
        ],
      ),
    );
  }
}
