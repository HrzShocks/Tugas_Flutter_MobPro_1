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
    final colorScheme = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colorScheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: Text(
          'Hapus Mata Pelajaran?',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
        content: Text(
          'Mata pelajaran "${subject.namaMapel}" (${subject.kelas}) akan dihapus dari daftar kelas Anda. Tindakan ini tidak dapat dibatalkan.',
          style: GoogleFonts.inter(
            fontSize: 14,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('BATAL'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.error,
              foregroundColor: colorScheme.onError,
            ),
            child: const Text('HAPUS'),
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
    final colorScheme = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colorScheme.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: Text(
          'Keluar dari Kelas?',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
        content: Text(
          'Anda akan keluar dari kelas "${subject.namaMapel}" (${subject.kelas}). Anda tetap bisa bergabung kembali nanti memakai kode kelas.',
          style: GoogleFonts.inter(
            fontSize: 14,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('BATAL'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.error,
              foregroundColor: colorScheme.onError,
            ),
            child: const Text('KELUAR'),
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
              tooltip: 'Kembali',
              icon: const Icon(Icons.arrow_back),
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
                    Icons.delete_outline,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  onPressed: () => _confirmDeleteSubject(liveSubject),
                ),
              ] else if (currentUid.isNotEmpty) ...[
                IconButton(
                  tooltip: 'Keluar dari Kelas',
                  icon: Icon(
                    Icons.logout,
                    color: Theme.of(context).colorScheme.error,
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
                    : SubmissionService().watchSubmissionsByMapel(
                        liveSubject.kodeMapel,
                        guruId: currentUid,
                      ),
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
                      // Header Mata Pelajaran M3
                      Container(
                        padding: const EdgeInsets.all(20),
                        color: Theme.of(context).colorScheme.surfaceContainerLow,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primaryContainer,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Icon(
                                    Icons.menu_book_outlined,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onPrimaryContainer,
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
                                        liveSubject.namaMapel,
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w800,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        'Guru: ${liveSubject.namaGuru}',
                                        style: GoogleFonts.inter(
                                          fontSize: 13.5,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurfaceVariant,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.meeting_room_outlined,
                                            size: 14,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .primary,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            'Kelas: ${liveSubject.kelas}',
                                            style: GoogleFonts.inter(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .primary,
                                            ),
                                          ),
                                          if (!_isSiswa &&
                                              liveSubject.jurusan
                                                  .isNotEmpty) ...[
                                            const SizedBox(width: 12),
                                            Icon(
                                              Icons.school_outlined,
                                              size: 14,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                            ),
                                            const SizedBox(width: 4),
                                            Flexible(
                                              child: Text(
                                                liveSubject.jurusan,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.inter(
                                                  fontSize: 13,
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .onSurfaceVariant,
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
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 10),
                                decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .secondaryContainer,
                                  borderRadius: BorderRadius.circular(12),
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
                                            fontSize: 11.5,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSecondaryContainer,
                                          ),
                                        ),
                                        Text(
                                          liveSubject.kodeMapel,
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w800,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSecondaryContainer,
                                            letterSpacing: 1.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                    IconButton(
                                      tooltip: 'Salin Kode',
                                      icon: Icon(
                                        Icons.content_copy,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSecondaryContainer,
                                      ),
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
                        const SizedBox(height: 14),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Row(
                            children: [
                              Expanded(
                                child: _buildStatCard(
                                  'Siswa',
                                  '${siswaIds.length}',
                                  Icons.people_outline,
                                  AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildStatCard(
                                  'Terkumpul',
                                  '${subList.length}',
                                  Icons.check_circle_outline,
                                  AppColors.statusSelesai,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildStatCard(
                                  'Total Tugas',
                                  '${subjectTasks.length}',
                                  Icons.assignment_outlined,
                                  AppColors.statusProses,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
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
                  backgroundColor:
                      Theme.of(context).colorScheme.primaryContainer,
                  child: Icon(
                    Icons.person_outline,
                    color: Theme.of(context).colorScheme.onPrimaryContainer,
                  ),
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
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: color.withValues(alpha: 0.1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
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