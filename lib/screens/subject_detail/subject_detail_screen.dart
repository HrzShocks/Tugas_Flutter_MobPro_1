import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/mapel_model.dart';
import '../../models/task_model.dart';
import '../../utils/app_colors.dart';
import '../../widgets/task_card.dart';

class SubjectDetailScreen extends StatefulWidget {
  final MapelModel subject;
  final String role;

  const SubjectDetailScreen({
    super.key,
    required this.subject,
    required this.role,
  });

  @override
  State<SubjectDetailScreen> createState() => _SubjectDetailScreenState();
}

class _SubjectDetailScreenState extends State<SubjectDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  bool get _isSiswa => widget.role.toLowerCase() == 'siswa';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: _isSiswa ? 2 : 3,
      vsync: this,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Mata Pelajaran'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('mata_pelajaran')
            .doc(widget.subject.kodeMapel)
            .snapshots(),
        builder: (context, mapelSnap) {
          final mapelData =
              mapelSnap.data?.data() as Map<String, dynamic>?;
          final liveSubject = mapelData != null
              ? MapelModel.fromFirestore(mapelData, widget.subject.kodeMapel)
              : widget.subject;
          final siswaIds = liveSubject.siswaIds;

          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('tugas')
                .where('mapel_id', isEqualTo: liveSubject.kodeMapel)
                .snapshots(),
            builder: (context, tugasSnap) {
              final tugasDocs = tugasSnap.data?.docs ?? [];

              return StreamBuilder<QuerySnapshot>(
                stream: _isSiswa
                    ? FirebaseFirestore.instance
                        .collection('pengumpulan_tugas')
                        .where('siswa_id', isEqualTo: currentUid)
                        .snapshots()
                    : FirebaseFirestore.instance
                        .collection('pengumpulan_tugas')
                        .where('mapel_id', isEqualTo: liveSubject.kodeMapel)
                        .snapshots(),
                builder: (context, subSnap) {
                  final subDocs = subSnap.data?.docs ?? [];

                  // Map pengumpulan khusus siswa yang login
                  final mySubmissions = <String, Map<String, dynamic>>{};
                  for (final doc in subDocs) {
                    final data = doc.data() as Map<String, dynamic>;
                    final tId = data['tugas_id']?.toString() ?? '';
                    if (tId.isNotEmpty) {
                      mySubmissions[tId] = data;
                    }
                  }

                  final subjectTasks = tugasDocs.map((doc) {
                    final task = TaskModel.fromFirestore(
                        doc.data() as Map<String, dynamic>, doc.id);

                    if (_isSiswa) {
                      final sub = mySubmissions[doc.id];
                      if (sub != null || task.submittedBy.contains(currentUid)) {
                        task.status = 'Selesai';
                        task.submissionLink =
                            sub?['tautan_tugas'] ?? task.submissionLink;
                        if (sub?['nilai'] != null) {
                          task.grade = sub!['nilai'].toString();
                        }
                      }
                    }
                    return task;
                  }).toList();

                  final activeTasks = subjectTasks
                      .where((t) => t.status == 'Belum Dikerjakan')
                      .toList();
                  final finishedTasks = subjectTasks
                      .where((t) =>
                          t.status == 'Selesai' ||
                          t.status == 'Selesai (Terlambat)')
                      .toList();

                  return Column(
                    children: [
                      // Header Mata Pelajaran
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          border: Border(
                            bottom:
                                BorderSide(color: AppColors.border, width: 1),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(Icons.class_rounded,
                                      color: Colors.white, size: 28),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        liveSubject.namaMapel,
                                        style: GoogleFonts.outfit(
                                          fontSize: 22,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Guru: ${liveSubject.namaGuru}',
                                        style: GoogleFonts.inter(
                                          fontSize: 14,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Icon(Icons.meeting_room_rounded,
                                              size: 14,
                                              color: AppColors.primary),
                                          const SizedBox(width: 4),
                                          Text(
                                            'Kelas: ${liveSubject.kelas}',
                                            style: GoogleFonts.inter(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                          if (!_isSiswa &&
                                              liveSubject.jurusan
                                                  .isNotEmpty) ...[
                                            const SizedBox(width: 12),
                                            Icon(Icons.school_rounded,
                                                size: 14,
                                                color: AppColors.textSecondary),
                                            const SizedBox(width: 4),
                                            Flexible(
                                              child: Text(
                                                liveSubject.jurusan,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.inter(
                                                  fontSize: 13,
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (!_isSiswa) ...[
                              const SizedBox(height: 20),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryLight
                                      .withValues(alpha: 0.3),
                                  borderRadius: BorderRadius.circular(12),
                                  border:
                                      Border.all(color: AppColors.primaryLight),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Kode Kelas (Bagikan ke Siswa)',
                                          style: GoogleFonts.inter(
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                        Text(
                                          liveSubject.kodeMapel,
                                          style: GoogleFonts.outfit(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.primary,
                                            letterSpacing: 1.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                    IconButton(
                                      icon: Icon(Icons.copy_rounded,
                                          color: AppColors.primary),
                                      onPressed: () {
                                        Clipboard.setData(ClipboardData(
                                            text: liveSubject.kodeMapel));
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: const Text(
                                                'Kode kelas disalin ke clipboard'),
                                            backgroundColor:
                                                AppColors.statusSelesai,
                                            behavior: SnackBarBehavior.floating,
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),

                      if (!_isSiswa) ...[
                        const SizedBox(height: 16),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Row(
                            children: [
                              Expanded(
                                child: _buildStatCard(
                                  'Siswa',
                                  '${siswaIds.length}',
                                  Icons.people_alt_rounded,
                                  AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildStatCard(
                                  'Terkumpul',
                                  '${subDocs.length}',
                                  Icons.check_circle_rounded,
                                  AppColors.statusSelesai,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildStatCard(
                                  'Total Tugas',
                                  '${subjectTasks.length}',
                                  Icons.assignment_rounded,
                                  AppColors.statusProses,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Tabs
                      TabBar(
                        controller: _tabController,
                        labelColor: AppColors.primary,
                        unselectedLabelColor: AppColors.textSecondary,
                        indicatorColor: AppColors.primary,
                        labelStyle:
                            GoogleFonts.inter(fontWeight: FontWeight.bold),
                        unselectedLabelStyle:
                            GoogleFonts.inter(fontWeight: FontWeight.w500),
                        tabs: [
                          const Tab(text: 'Tugas Aktif'),
                          const Tab(text: 'Tugas Selesai'),
                          if (!_isSiswa) const Tab(text: 'Siswa'),
                        ],
                      ),

                      // Tab Views
                      Expanded(
                        child: TabBarView(
                          controller: _tabController,
                          children: [
                            _buildTaskList(activeTasks),
                            _buildTaskList(finishedTasks),
                            if (!_isSiswa) _buildJoinedStudentsTab(siswaIds),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildJoinedStudentsTab(List<String> siswaIds) {
    if (siswaIds.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Belum ada siswa yang bergabung.\nBagikan kode kelas "${widget.subject.kodeMapel}" kepada siswa.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(color: AppColors.textSecondary),
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(24),
      itemCount: siswaIds.length,
      separatorBuilder: (context, index) =>
          Divider(color: AppColors.divider, height: 32),
      itemBuilder: (context, index) {
        final studentUid = siswaIds[index];
        return FutureBuilder<DocumentSnapshot>(
          future: FirebaseFirestore.instance
              .collection('users')
              .doc(studentUid)
              .get(),
          builder: (context, userSnap) {
            final userData =
                userSnap.data?.data() as Map<String, dynamic>? ?? {};
            final namaSiswa =
                (userData['nama_lengkap']?.toString().isNotEmpty ?? false)
                    ? userData['nama_lengkap'].toString()
                    : 'Memuat nama siswa...';
            final subInfo =
                (userData['nomor_induk']?.toString().isNotEmpty ?? false)
                    ? 'NISN: ${userData['nomor_induk']}'
                    : (userData['email']?.toString() ?? studentUid);

            return Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: AppColors.primaryLight,
                  child: Icon(Icons.person, color: AppColors.primary),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        namaSiswa,
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subInfo,
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildStatCard(
      String title, String count, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 12),
          Text(
            count,
            style: GoogleFonts.outfit(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            title,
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

  Widget _buildTaskList(List<TaskModel> tasks) {
    if (tasks.isEmpty) {
      return Center(
        child: Text(
          'Belum ada tugas',
          style: GoogleFonts.inter(color: AppColors.textSecondary),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: tasks.length,
      itemBuilder: (context, index) {
        return TaskCard(
          task: tasks[index],
          role: widget.role,
        );
      },
    );
  }
}