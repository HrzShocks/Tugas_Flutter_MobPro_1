import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/task_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_palette.dart';
import '../../widgets/task_card.dart';
import '../notification/notification_screen.dart';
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

    return SizedBox(
      height: 42,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        separatorBuilder: (context, index) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final filter = filters[index];
          final isSelected = _selectedFilter == filter;
          final count = filter == 'Semua'
              ? allTasks.length
              : (filter == 'Selesai' ? finishedCount : activeCount);

          Gradient activeGradient = AppPalette.buttonGradient;
          Color glowColor = AppPalette.indigo;
          if (filter == 'Selesai') {
            activeGradient = AppPalette.emeraldGradient;
            glowColor = AppPalette.emerald;
          } else if (filter == 'Belum' || filter == 'Berjalan') {
            activeGradient = AppPalette.amberGradient;
            glowColor = AppPalette.amber;
          }

          return GestureDetector(
            onTap: () => setState(() => _selectedFilter = filter),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: BoxDecoration(
                gradient: isSelected ? activeGradient : null,
                color: isSelected ? null : AppPalette.cardSurface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected
                      ? Colors.transparent
                      : AppPalette.subtleBorder,
                ),
                boxShadow:
                    isSelected ? AppPalette.glowShadow(glowColor) : null,
              ),
              child: Text(
                '$filter ($count)',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? Colors.white : AppColors.textSecondary,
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
                  boxShadow: AppPalette.glowShadow(AppPalette.indigo),
                ),
                child: FloatingActionButton.extended(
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
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
      body: AppPalette.buildAuroraBackground(
        child: SafeArea(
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
                          'Daftar Tugas',
                          style: GoogleFonts.outfit(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _isSiswa
                              ? 'Temukan dan kumpulkan semua tugasmu'
                              : 'Pantau dan nilai seluruh tugas siswa',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: AppPalette.cardSurface,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppPalette.subtleBorder),
                        boxShadow: AppPalette.cardShadow,
                      ),
                      child: IconButton(
                        icon: Icon(
                          Icons.notifications_none_rounded,
                          color: AppColors.textPrimary,
                        ),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  NotificationScreen(role: widget.role),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),

              // Search Bar
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: AppPalette.cardSurface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppPalette.subtleBorder),
                    boxShadow: AppPalette.cardShadow,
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
                      icon: const Icon(Icons.search_rounded,
                          color: AppPalette.indigo),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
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
                    ? Center(
                        child: Text(
                          'Sesi tidak ditemukan. Silakan login ulang.',
                          style:
                              GoogleFonts.inter(color: AppColors.textSecondary),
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
    );
  }

  Widget _buildGuruTaskList(String guruId) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('tugas')
          .where('guru_id', isEqualTo: guruId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data?.docs ?? [];
        final allTasks = docs
            .map((doc) => TaskModel.fromFirestore(
                doc.data() as Map<String, dynamic>, doc.id))
            .toList();

        final filteredTasks = _applyFilterAndSearch(allTasks);

        return Column(
          children: [
            _buildFilterRow(allTasks),
            const SizedBox(height: 16),
            Expanded(
              child: filteredTasks.isEmpty
                  ? _buildEmptyState(
                      _searchQuery.isNotEmpty
                          ? 'Tugas Tidak Ditemukan'
                          : 'Belum Ada Tugas',
                      _searchQuery.isNotEmpty
                          ? 'Coba kata kunci pencarian lain.'
                          : 'Tekan tombol BUAT TUGAS di pojok kanan bawah untuk menambahkan tugas baru.',
                    )
                  : ListView.builder(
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
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('mata_pelajaran')
          .where('siswa_ids', arrayContains: siswaId)
          .snapshots(),
      builder: (context, mapelSnap) {
        if (mapelSnap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final mapelDocs = mapelSnap.data?.docs ?? [];
        if (mapelDocs.isEmpty) {
          return _buildEmptyState(
            'Belum Bergabung ke Kelas',
            'Gabung kelas terlebih dahulu di menu Pelajaran agar tugas dari guru muncul di sini.',
          );
        }

        final kodeMapelList = mapelDocs
            .map((doc) {
              final data = doc.data() as Map<String, dynamic>;
              return (data['kode_mapel'] ?? doc.id)
                  .toString()
                  .trim()
                  .toLowerCase();
            })
            .where((kode) => kode.isNotEmpty)
            .toSet()
            .take(30)
            .toList();

        if (kodeMapelList.isEmpty) {
          return _buildEmptyState(
            'Belum Bergabung ke Kelas',
            'Gabung kelas terlebih dahulu di menu Pelajaran agar tugas dari guru muncul di sini.',
          );
        }

        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('tugas')
              .where('mapel_id', whereIn: kodeMapelList)
              .snapshots(),
          builder: (context, tugasSnap) {
            if (tugasSnap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final tugasDocs = tugasSnap.data?.docs ?? [];

            return StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('pengumpulan_tugas')
                  .where('siswa_id', isEqualTo: siswaId)
                  .snapshots(),
              builder: (context, submissionSnap) {
                final submittedMap = <String, Map<String, dynamic>>{};
                for (final doc in (submissionSnap.data?.docs ?? [])) {
                  final data = doc.data() as Map<String, dynamic>;
                  final tId = data['tugas_id']?.toString() ?? '';
                  if (tId.isNotEmpty) {
                    submittedMap[tId] = data;
                  }
                }

                final allTasks = tugasDocs.map((doc) {
                  final task = TaskModel.fromFirestore(
                      doc.data() as Map<String, dynamic>, doc.id);
                  final submission = submittedMap[doc.id];
                  if (submission != null ||
                      task.submittedBy.contains(siswaId)) {
                    task.status = 'Selesai';
                    task.submissionLink =
                        submission?['tautan_tugas']?.toString() ??
                            task.submissionLink;
                    task.submittedDate =
                        submission?['waktu_kumpul']?.toString() ??
                            task.submittedDate;
                    if (submission?['nilai'] != null) {
                      task.grade = submission!['nilai'].toString();
                    }
                    if (submission?['catatan_guru'] != null) {
                      task.feedback = submission!['catatan_guru'].toString();
                    }
                  }
                  return task;
                }).toList();

                final filteredTasks = _applyFilterAndSearch(allTasks);

                return Column(
                  children: [
                    _buildFilterRow(allTasks),
                    const SizedBox(height: 16),
                    Expanded(
                      child: filteredTasks.isEmpty
                          ? _buildEmptyState(
                              _searchQuery.isNotEmpty
                                  ? 'Tugas Tidak Ditemukan'
                                  : 'Tidak Ada Tugas di Kategori Ini',
                              'Coba pilih filter lain atau periksa kembali nanti.',
                            )
                          : ListView.builder(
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

  Widget _buildEmptyState(String title, String subtitle) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: AppPalette.buttonGradient,
                shape: BoxShape.circle,
                boxShadow: AppPalette.glowShadow(AppPalette.indigo),
              ),
              child: const Icon(
                Icons.assignment_turned_in_rounded,
                size: 36,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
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
}