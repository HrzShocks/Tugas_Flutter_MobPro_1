import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/mapel_model.dart';
import '../../models/pengumpulan_model.dart';
import '../../models/task_model.dart';
import '../../services/auth_service.dart';
import '../../services/mapel_service.dart';
import '../../services/submission_service.dart';
import '../../services/task_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/task_card.dart';
import '../subject_form/subject_form_screen.dart';
import 'widgets/subject_grade_recap_tab.dart';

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
      length: _isSiswa ? 3 : 4,
      vsync: this,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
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
      ),
    );
  }

  Future<void> _confirmDeleteSubject(MapelModel subject) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Hapus Mata Pelajaran?',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        content: Text(
          'Mata pelajaran "${subject.namaMapel}" (${subject.kelas}) akan dihapus dari daftar kelas Anda. Tindakan ini tidak dapat dibatalkan.',
          style: GoogleFonts.inter(
            fontSize: 14,
            color: AppColors.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              'BATAL',
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.bold,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.statusBelum,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              'HAPUS',
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await MapelService().hapusMataPelajaran(subject.kodeMapel);
      if (!mounted) return;
      _showSnackBar(
        'Mata pelajaran "${subject.namaMapel}" berhasil dihapus',
        AppColors.statusSelesai,
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Gagal menghapus mata pelajaran: $e', AppColors.statusBelum);
    }
  }

  Future<void> _confirmLeaveClass(MapelModel subject, String siswaId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Keluar dari Kelas?',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        content: Text(
          'Anda akan keluar dari kelas "${subject.namaMapel}" (${subject.kelas}). Anda tetap bisa bergabung kembali nanti memakai kode kelas.',
          style: GoogleFonts.inter(
            fontSize: 14,
            color: AppColors.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              'BATAL',
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.bold,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.statusBelum,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              'KELUAR',
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await MapelService().keluarKelas(
        kodeKelas: subject.kodeMapel,
        siswaId: siswaId,
      );
      if (!mounted) return;
      _showSnackBar(
        'Berhasil keluar dari kelas "${subject.namaMapel}"',
        AppColors.statusSelesai,
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Gagal keluar dari kelas: $e', AppColors.statusBelum);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';

    return StreamBuilder<MapelModel?>(
      stream: MapelService().watchMapelById(widget.subject.kodeMapel),
      builder: (context, mapelSnap) {
        final liveSubject = mapelSnap.data ?? widget.subject;
        final siswaIds = liveSubject.siswaIds;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Detail Mata Pelajaran'),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              if (!_isSiswa) ...[
                IconButton(
                  tooltip: 'Edit Mata Pelajaran',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            SubjectFormScreen(mapelToEdit: liveSubject),
                      ),
                    );
                  },
                ),
                IconButton(
                  tooltip: 'Hapus Mata Pelajaran',
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.statusBelum,
                  ),
                  onPressed: () => _confirmDeleteSubject(liveSubject),
                ),
              ] else if (currentUid.isNotEmpty) ...[
                IconButton(
                  tooltip: 'Keluar dari Kelas',
                  icon: Icon(
                    Icons.logout_rounded,
                    color: AppColors.statusBelum,
                  ),
                  onPressed: () => _confirmLeaveClass(liveSubject, currentUid),
                ),
              ],
            ],
          ),
          body: StreamBuilder<List<TaskModel>>(
            stream: TaskService().watchTasksByMapel(liveSubject.kodeMapel),
            builder: (context, tugasSnap) {
              final rawTasks = tugasSnap.data ?? [];

              return StreamBuilder<List<PengumpulanModel>>(
                stream: _isSiswa
                    ? SubmissionService().watchSubmissionsByStudent(currentUid)
                    : SubmissionService()
                        .watchSubmissionsByMapel(liveSubject.kodeMapel),
                builder: (context, subSnap) {
                  final subList = subSnap.data ?? [];

                  // Map pengumpulan khusus siswa yang login
                  final mySubmissions = <String, PengumpulanModel>{
                    for (final sub in subList)
                      if (sub.tugasId.isNotEmpty) sub.tugasId: sub,
                  };

                  final subjectTasks = rawTasks.map((task) {
                    if (_isSiswa) {
                      final sub = task.id != null ? mySubmissions[task.id] : null;
                      if (sub != null || task.submittedBy.contains(currentUid)) {
                        task.status = 'Selesai';
                        if (sub != null) {
                          task.submissionLink = sub.tautanTugas.isNotEmpty
                              ? sub.tautanTugas
                              : task.submissionLink;
                          if (sub.nilai != null) {
                            task.grade = sub.nilai;
                          }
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
                                  '${subList.length}',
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
                        isScrollable: true,
                        tabAlignment: TabAlignment.start,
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
                          const Tab(text: 'Rekap Nilai'),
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
                            SubjectGradeRecapTab(
                              namaMapel: liveSubject.namaMapel,
                              kelas: liveSubject.kelas,
                              isSiswa: _isSiswa,
                              subjectTasks: subjectTasks,
                              submissions: subList,
                              totalStudents: siswaIds.length,
                            ),
                            if (!_isSiswa) _buildJoinedStudentsTab(siswaIds),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        );
      },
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
        return FutureBuilder<Map<String, dynamic>>(
          future: AuthService().getUserProfileMap(studentUid),
          builder: (context, userSnap) {
            final userData = userSnap.data ?? const <String, dynamic>{};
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