import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/task_model.dart';
import '../../utils/app_colors.dart';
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

  @override
  Widget build(BuildContext context) {
    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';

    final filters = _isSiswa
        ? ['Semua', 'Belum', 'Selesai']
        : ['Semua', 'Berjalan', 'Selesai'];

    if (!filters.contains(_selectedFilter)) {
      _selectedFilter = 'Semua';
    }

    return Scaffold(
      floatingActionButton: _isSiswa
          ? null
          : Padding(
              padding: const EdgeInsets.only(bottom: 100.0),
              child: FloatingActionButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const TaskFormScreen(),
                    ),
                  );
                },
                backgroundColor: AppColors.primary,
                elevation: 4,
                child: const Icon(
                  Icons.add_rounded,
                  color: Colors.white,
                  size: 28,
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
                            ? 'Temukan dan kelola semua tugasmu'
                            : 'Pantau semua tugas siswa',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.notifications_none_rounded,
                      color: AppColors.textSecondary,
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
                ],
              ),
            ),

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
                    icon: Icon(Icons.search_rounded, color: AppColors.primary),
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

            // Filter Chips
            SizedBox(
              height: 40,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                scrollDirection: Axis.horizontal,
                itemCount: filters.length,
                separatorBuilder: (context, index) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final filter = filters[index];
                  final isSelected = _selectedFilter == filter;
                  return ChoiceChip(
                    label: Text(filter),
                    selected: isSelected,
                    onSelected: (selected) {
                      if (selected) setState(() => _selectedFilter = filter);
                    },
                    labelStyle: GoogleFonts.inter(
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w500,
                      color:
                          isSelected ? Colors.white : AppColors.textSecondary,
                    ),
                    backgroundColor: AppColors.surface,
                    selectedColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color:
                            isSelected ? AppColors.primary : AppColors.border,
                      ),
                    ),
                    showCheckmark: false,
                  );
                },
              ),
            ),

            const SizedBox(height: 16),

            // Task List Real-Time dari Firestore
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

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                'Gagal memuat daftar tugas: ${snapshot.error}',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(color: AppColors.textSecondary),
              ),
            ),
          );
        }

        final docs = snapshot.data?.docs ?? [];
        final allTasks = docs
            .map((doc) => TaskModel.fromFirestore(
                doc.data() as Map<String, dynamic>, doc.id))
            .toList();

        final filteredTasks = _applyFilterAndSearch(allTasks);

        if (filteredTasks.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                _searchQuery.isNotEmpty
                    ? 'Tugas tidak ditemukan'
                    : 'Belum ada tugas.\nTekan tombol + di pojok kanan bawah untuk membuat tugas.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(color: AppColors.textSecondary),
              ),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 120),
          itemCount: filteredTasks.length,
          itemBuilder: (context, index) {
            return TaskCard(task: filteredTasks[index], role: widget.role);
          },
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

        if (mapelSnap.hasError) {
          return Center(
            child: Text(
              'Gagal memuat data kelas',
              style: GoogleFonts.inter(color: AppColors.textSecondary),
            ),
          );
        }

        final mapelDocs = mapelSnap.data?.docs ?? [];
        if (mapelDocs.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                'Belum ada tugas.\nGabung kelas terlebih dahulu di menu Pelajaran.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(color: AppColors.textSecondary),
              ),
            ),
          );
        }

        final kodeMapelSet = mapelDocs
            .map((doc) {
              final data = doc.data() as Map<String, dynamic>;
              return (data['kode_mapel'] ?? doc.id)
                  .toString()
                  .trim()
                  .toLowerCase();
            })
            .where((kode) => kode.isNotEmpty)
            .toSet();

        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('tugas').snapshots(),
          builder: (context, tugasSnap) {
            if (tugasSnap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (tugasSnap.hasError) {
              return Center(
                child: Text(
                  'Gagal memuat daftar tugas',
                  style: GoogleFonts.inter(color: AppColors.textSecondary),
                ),
              );
            }

            final tugasDocs = (tugasSnap.data?.docs ?? []).where((doc) {
              final data = doc.data() as Map<String, dynamic>;
              final mapelId = (data['mapel_id'] ?? data['subjectCode'] ?? '')
                  .toString()
                  .trim()
                  .toLowerCase();
              return kodeMapelSet.contains(mapelId);
            }).toList();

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

                if (filteredTasks.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Text(
                        _searchQuery.isNotEmpty
                            ? 'Tidak ada tugas yang cocok dengan pencarian'
                            : 'Belum ada tugas di kelas yang kamu ikuti.',
                        textAlign: TextAlign.center,
                        style:
                            GoogleFonts.inter(color: AppColors.textSecondary),
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 120),
                  itemCount: filteredTasks.length,
                  itemBuilder: (context, index) {
                    return TaskCard(
                      task: filteredTasks[index],
                      role: widget.role,
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}