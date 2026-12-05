import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/mapel_model.dart';
import '../../models/pengumpulan_model.dart';
import '../../models/task_model.dart';
import '../../services/mapel_service.dart';
import '../../services/submission_service.dart';
import '../../services/task_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_palette.dart';
import '../../widgets/app_empty_state.dart';
import '../../widgets/glass_surface.dart';
import '../../widgets/notification_bell_button.dart';
import '../../widgets/responsive_container.dart';
import '../../widgets/shimmer_skeleton.dart';
import '../../widgets/tactile_tap.dart';
import '../../widgets/task_card.dart';
import '../task_form/task_form_screen.dart';

class TaskListScreen extends StatefulWidget {
  final String role;
  const TaskListScreen({super.key, required this.role});

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  final _searchController = TextEditingController();
  String _selectedFilter = 'Semua';
  String _searchQuery = '';

  bool get _isSiswa => widget.role.toLowerCase() == 'siswa';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _selectedFilter = 'Semua';
    });
  }

  List<TaskModel> _applyFilterAndSearch(List<TaskModel> tasks) {
    return tasks.where((task) {
      final query = _searchQuery.trim().toLowerCase();
      final matchesSearch = query.isEmpty ||
          task.title.toLowerCase().contains(query) ||
          task.subject.toLowerCase().contains(query) ||
          task.className.toLowerCase().contains(query);

      if (!matchesSearch) return false;

      if (_selectedFilter == 'Semua') return true;

      final isFinished = task.status == 'Selesai' ||
          task.status == 'Selesai (Terlambat)';

      if (_isSiswa) {
        if (_selectedFilter == 'Belum' && !isFinished) return true;
        if (_selectedFilter == 'Selesai' && isFinished) return true;
      } else {
        if (_selectedFilter == 'Berjalan' && !isFinished) return true;
        if (_selectedFilter == 'Selesai' && isFinished) return true;
      }

      return false;
    }).toList();
  }

  Widget _buildFilterRow(List<TaskModel> allTasks) {
    final filters = _isSiswa
        ? ['Semua', 'Belum', 'Selesai']
        : ['Semua', 'Berjalan', 'Selesai'];

    if (!filters.contains(_selectedFilter)) {
      _selectedFilter = 'Semua';
    }

    final finishedCount = allTasks
        .where((t) =>
            t.status == 'Selesai' || t.status == 'Selesai (Terlambat)')
        .length;
    final activeCount = allTasks.length - finishedCount;
    final isDark = AppPalette.isDark;

    return SizedBox(
      height: 44,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: filters.length,
        separatorBuilder: (context, index) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final filter = filters[index];
          final isSelected = _selectedFilter == filter;
          final count = filter == 'Semua'
              ? allTasks.length
              : (filter == 'Selesai' ? finishedCount : activeCount);

          Color accentTint = AppPalette.oceanBright;
          if (filter == 'Selesai') {
            accentTint = AppPalette.emerald;
          } else if (filter == 'Belum' || filter == 'Berjalan') {
            accentTint = AppPalette.amber;
          }

          return TactileTap(
            semanticLabel: 'Filter $filter ($count)',
            onTap: () => setState(() => _selectedFilter = filter),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: BoxDecoration(
                color: isSelected
                    ? accentTint.withValues(alpha: isDark ? 0.24 : 0.14)
                    : AppPalette.cardSurface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: isSelected
                      ? accentTint.withValues(alpha: 0.45)
                      : AppPalette.subtleBorder,
                  width: isSelected ? 1.3 : 1.0,
                ),
                boxShadow: isSelected
                    ? AppPalette.glowShadow(accentTint)
                    : null,
              ),
              child: Text(
                '$filter ($count)',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? accentTint : AppColors.textSecondary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Scaffold(
      floatingActionButton: _isSiswa
          ? null
          : Padding(
              padding: const EdgeInsets.only(bottom: 100.0),
              child: Container(
                decoration: BoxDecoration(
                  gradient: AppPalette.buttonGradient,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.34),
                    width: 1.1,
                  ),
                  boxShadow: AppPalette.glowShadow(AppPalette.oceanBright),
                ),
                child: FloatingActionButton.extended(
                  heroTag: 'fab_buat_tugas',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const TaskFormScreen(),
                      ),
                    );
                  },
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  highlightElevation: 0,
                  icon: const Icon(Icons.add_rounded, color: Colors.white),
                  label: Text(
                    'BUAT TUGAS',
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
                              'Daftar Tugas',
                              style: GoogleFonts.outfit(
                                fontSize: 28,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.5,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _isSiswa
                                  ? 'Temukan dan kumpulkan semua tugasmu'
                                  : 'Pantau dan nilai seluruh tugas siswa',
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
                        hintText: 'Cari judul tugas, mapel, kelas...',
                        hintStyle:
                            GoogleFonts.inter(color: AppColors.textSecondary),
                        border: InputBorder.none,
                        icon: Icon(Icons.search_rounded,
                            color: AppColors.primary),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                tooltip: 'Hapus pencarian',
                                icon: Icon(
                                  Icons.close_rounded,
                                  size: 18,
                                  color: AppColors.textSecondary,
                                ),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {
                                    _searchQuery = '';
                                  });
                                },
                              )
                            : null,
                      ),
                    ),
                  ),
                ),

                // Task List + Filter Pills
                Expanded(
                  child: currentUid.isEmpty
                      ? _buildEmptyWrapper(
                          const AppEmptyState(
                            icon: Icons.lock_clock_rounded,
                            title: 'Sesi Tidak Ditemukan',
                            subtitle:
                                'Silakan login kembali untuk melihat daftar tugas Anda.',
                          ),
                        )
                      : (_isSiswa
                          ? _buildSiswaTaskList(currentUid)
                          : _buildGuruTaskList(currentUid)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGuruTaskList(String guruId) {
    return StreamBuilder<List<TaskModel>>(
      stream: TaskService().watchTasksByGuru(guruId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const ShimmerListPlaceholder(itemCount: 4);
        }

        if (snapshot.hasError) {
          return _buildEmptyWrapper(
            const AppEmptyState(
              icon: Icons.cloud_off_rounded,
              title: 'Gagal Memuat Tugas',
              subtitle: 'Periksa koneksi internet Anda lalu coba lagi.',
              iconGradient: AppPalette.roseGradient,
              glowColor: AppPalette.rose,
            ),
          );
        }

        final allTasks = snapshot.data ?? [];
        final filteredTasks = _applyFilterAndSearch(allTasks);
        final isFiltered =
            _searchQuery.isNotEmpty || _selectedFilter != 'Semua';

        return Column(
          children: [
            _buildFilterRow(allTasks),
            const SizedBox(height: 16),
            Expanded(
              child: filteredTasks.isEmpty
                  ? _buildEmptyWrapper(
                      AppEmptyState(
                        icon: isFiltered
                            ? Icons.search_off_rounded
                            : Icons.assignment_turned_in_rounded,
                        title: isFiltered
                            ? 'Tugas Tidak Ditemukan'
                            : 'Belum Ada Tugas',
                        subtitle: isFiltered
                            ? 'Coba ubah kata kunci atau pilih kategori filter lainnya.'
                            : 'Tambahkan tugas pertama agar siswa di kelas Anda dapat mulai mengerjakan.',
                        actionLabel:
                            isFiltered ? 'Reset Filter' : 'Buat Tugas Baru',
                        actionIcon: isFiltered
                            ? Icons.refresh_rounded
                            : Icons.add_rounded,
                        onAction: isFiltered
                            ? _resetFilters
                            : () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const TaskFormScreen(),
                                  ),
                                );
                              },
                      ),
                    )
                  : ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(24, 4, 24, 120),
                      itemCount: filteredTasks.length,
                      itemBuilder: (context, index) {
                        return TaskCard(
                          task: filteredTasks[index],
                          role: widget.role,
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSiswaTaskList(String siswaId) {
    return StreamBuilder<List<MapelModel>>(
      stream: MapelService().getMapelSiswa(siswaId),
      builder: (context, mapelSnap) {
        if (mapelSnap.connectionState == ConnectionState.waiting) {
          return const ShimmerListPlaceholder(itemCount: 4);
        }

        if (mapelSnap.hasError) {
          return _buildEmptyWrapper(
            const AppEmptyState(
              icon: Icons.cloud_off_rounded,
              title: 'Gagal Memuat Kelas',
              subtitle: 'Periksa koneksi internet Anda lalu coba lagi.',
              iconGradient: AppPalette.roseGradient,
              glowColor: AppPalette.rose,
            ),
          );
        }

        final mapelList = mapelSnap.data ?? [];
        if (mapelList.isEmpty) {
          return _buildEmptyWrapper(
            const AppEmptyState(
              icon: Icons.vpn_key_rounded,
              title: 'Belum Bergabung ke Kelas',
              subtitle:
                  'Gabung kelas terlebih dahulu di menu Pelajaran agar tugas dari guru muncul di sini.',
              iconGradient: AppPalette.cyanGradient,
              glowColor: AppPalette.cyan,
            ),
          );
        }

        final kodeMapelList = mapelList.map((m) => m.kodeMapel).toList();

        return StreamBuilder<List<TaskModel>>(
          stream: TaskService().watchTasksByMapelIds(kodeMapelList),
          builder: (context, tugasSnap) {
            if (tugasSnap.connectionState == ConnectionState.waiting) {
              return const ShimmerListPlaceholder(itemCount: 4);
            }

            if (tugasSnap.hasError) {
              return _buildEmptyWrapper(
                const AppEmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: 'Gagal Memuat Tugas',
                  subtitle: 'Periksa koneksi internet Anda lalu coba lagi.',
                  iconGradient: AppPalette.roseGradient,
                  glowColor: AppPalette.rose,
                ),
              );
            }

            final rawTasks = tugasSnap.data ?? [];

            return StreamBuilder<List<PengumpulanModel>>(
              stream: SubmissionService().watchSubmissionsByStudent(siswaId),
              builder: (context, submissionSnap) {
                final submittedMap = <String, PengumpulanModel>{
                  for (final sub in (submissionSnap.data ?? []))
                    if (sub.tugasId.isNotEmpty) sub.tugasId: sub,
                };

                final allTasks = rawTasks.map((task) {
                  final submission =
                      task.id != null ? submittedMap[task.id] : null;
                  if (submission != null ||
                      task.submittedBy.contains(siswaId)) {
                    task.status = 'Selesai';
                    if (submission != null) {
                      task.submissionLink = submission.tautanTugas.isNotEmpty
                          ? submission.tautanTugas
                          : task.submissionLink;
                      task.submittedDate = submission.waktuKumpul.isNotEmpty
                          ? submission.waktuKumpul
                          : task.submittedDate;
                      if (submission.nilai != null) {
                        task.grade = submission.nilai;
                      }
                      if (submission.catatanGuru != null) {
                        task.feedback = submission.catatanGuru;
                      }
                    }
                  }
                  return task;
                }).toList();

                final filteredTasks = _applyFilterAndSearch(allTasks);
                final isFiltered =
                    _searchQuery.isNotEmpty || _selectedFilter != 'Semua';

                return Column(
                  children: [
                    _buildFilterRow(allTasks),
                    const SizedBox(height: 16),
                    Expanded(
                      child: filteredTasks.isEmpty
                          ? _buildEmptyWrapper(
                              AppEmptyState(
                                icon: isFiltered
                                    ? Icons.search_off_rounded
                                    : Icons.assignment_turned_in_rounded,
                                title: isFiltered
                                    ? 'Tugas Tidak Ditemukan'
                                    : 'Belum Ada Tugas di Kelas',
                                subtitle: isFiltered
                                    ? 'Coba pilih filter lain atau reset pencarian.'
                                    : 'Semua tugas dari kelas yang kamu ikuti akan tampil otomatis di sini.',
                                actionLabel: isFiltered ? 'Reset Filter' : null,
                                actionIcon:
                                    isFiltered ? Icons.refresh_rounded : null,
                                onAction: isFiltered ? _resetFilters : null,
                              ),
                            )
                          : ListView.builder(
                              physics: const BouncingScrollPhysics(),
                              padding:
                                  const EdgeInsets.fromLTRB(24, 4, 24, 120),
                              itemCount: filteredTasks.length,
                              itemBuilder: (context, index) {
                                return TaskCard(
                                  task: filteredTasks[index],
                                  role: widget.role,
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildEmptyWrapper(Widget child) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 120),
      child: child,
    );
  }
}
