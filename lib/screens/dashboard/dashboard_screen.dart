import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/mapel_model.dart';
import '../../models/pengumpulan_model.dart';
import '../../models/task_model.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/mapel_service.dart';
import '../../services/submission_service.dart';
import '../../services/task_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_palette.dart';
import '../../widgets/app_empty_state.dart';
import '../../widgets/notification_bell_button.dart';
import '../../widgets/responsive_container.dart';
import '../../widgets/shimmer_skeleton.dart';
import '../../widgets/tactile_tap.dart';
import '../../widgets/task_card.dart';
import '../subject/subject_screen.dart';
import '../subject_form/subject_form_screen.dart';
import '../task_form/task_form_screen.dart';
import '../task_list/task_list_screen.dart';

class DashboardScreen extends StatelessWidget {
  final String? role;
  final ValueChanged<int>? onNavigateTab;

  const DashboardScreen({
    super.key,
    this.role,
    this.onNavigateTab,
  });

  String _timeGreeting() {
    final hour = DateTime.now().hour;
    if (hour >= 4 && hour < 11) return 'Selamat Pagi';
    if (hour >= 11 && hour < 15) return 'Selamat Siang';
    if (hour >= 15 && hour < 19) return 'Selamat Sore';
    return 'Selamat Malam';
  }

  void _openTabOrPush(BuildContext context, int tabIndex, Widget fallbackPage) {
    if (onNavigateTab != null) {
      onNavigateTab!(tabIndex);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => fallbackPage),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final currentUid = currentUser?.uid ?? '';

    return Scaffold(
      body: AppPalette.buildAuroraBackground(
        child: SafeArea(
          bottom: false,
          child: FutureBuilder<UserModel?>(
            future: AuthService().getCurrentUserProfile(),
            builder: (context, userSnapshot) {
              final userProfile = userSnapshot.data;
              final displayName = (userProfile != null &&
                      userProfile.namaLengkap.isNotEmpty)
                  ? userProfile.namaLengkap
                  : (currentUser?.displayName ?? 'Pengguna');

              final activeRole = role ??
                  (userProfile?.role.toLowerCase() == 'guru'
                      ? 'Guru'
                      : 'Siswa');
              final isSiswa = activeRole.toLowerCase() == 'siswa';

              return isSiswa
                  ? _buildSiswaDashboard(
                      context, currentUid, displayName, activeRole)
                  : _buildGuruDashboard(
                      context, currentUid, displayName, activeRole);
            },
          ),
        ),
      ),
    );
  }

  Widget _buildGuruDashboard(
    BuildContext context,
    String guruId,
    String displayName,
    String activeRole,
  ) {
    return StreamBuilder<List<TaskModel>>(
      stream: TaskService().watchTasksByGuru(guruId),
      builder: (context, snapshot) {
        final tasks = snapshot.data ?? [];

        return _buildDashboardContent(
          context: context,
          displayName: displayName,
          activeRole: activeRole,
          isSiswa: false,
          tasks: tasks,
          isLoading: snapshot.connectionState == ConnectionState.waiting,
          hasError: snapshot.hasError,
        );
      },
    );
  }

  Widget _buildSiswaDashboard(
    BuildContext context,
    String siswaId,
    String displayName,
    String activeRole,
  ) {
    return StreamBuilder<List<MapelModel>>(
      stream: MapelService().getMapelSiswa(siswaId),
      builder: (context, mapelSnap) {
        if (mapelSnap.connectionState == ConnectionState.waiting) {
          return _buildDashboardContent(
            context: context,
            displayName: displayName,
            activeRole: activeRole,
            isSiswa: true,
            tasks: [],
            isLoading: true,
          );
        }

        if (mapelSnap.hasError) {
          return _buildDashboardContent(
            context: context,
            displayName: displayName,
            activeRole: activeRole,
            isSiswa: true,
            tasks: [],
            isLoading: false,
            hasError: true,
          );
        }

        final mapelList = mapelSnap.data ?? [];
        if (mapelList.isEmpty) {
          return _buildDashboardContent(
            context: context,
            displayName: displayName,
            activeRole: activeRole,
            isSiswa: true,
            tasks: [],
            isLoading: false,
          );
        }

        final kodeMapelList = mapelList.map((m) => m.kodeMapel).toList();

        return StreamBuilder<List<TaskModel>>(
          stream: TaskService().watchTasksByMapelIds(kodeMapelList),
          builder: (context, tugasSnap) {
            final rawTasks = tugasSnap.data ?? [];

            return StreamBuilder<List<PengumpulanModel>>(
              stream: SubmissionService().watchSubmissionsByStudent(siswaId),
              builder: (context, subSnap) {
                final submittedIds = (subSnap.data ?? [])
                    .map((s) => s.tugasId)
                    .where((id) => id.isNotEmpty)
                    .toSet();

                final tasks = rawTasks.map((task) {
                  if ((task.id != null && submittedIds.contains(task.id)) ||
                      task.submittedBy.contains(siswaId)) {
                    task.status = 'Selesai';
                  }
                  return task;
                }).toList();

                return _buildDashboardContent(
                  context: context,
                  displayName: displayName,
                  activeRole: activeRole,
                  isSiswa: true,
                  tasks: tasks,
                  isLoading:
                      tugasSnap.connectionState == ConnectionState.waiting,
                  hasError: tugasSnap.hasError,
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildDashboardContent({
    required BuildContext context,
    required String displayName,
    required String activeRole,
    required bool isSiswa,
    required List<TaskModel> tasks,
    required bool isLoading,
    bool hasError = false,
  }) {
    final totalTugas = tasks.length;
    final selesaiCount = tasks.where((t) => t.status == 'Selesai').length;
    final belumSelesaiCount = totalTugas - selesaiCount;
    final progressRatio =
        totalTugas == 0 ? 0.0 : (selesaiCount / totalTugas).clamp(0.0, 1.0);

    final priorityTasks = [...tasks]..sort((a, b) {
        final aDone = a.status == 'Selesai' || a.status == 'Selesai (Terlambat)';
        final bDone = b.status == 'Selesai' || b.status == 'Selesai (Terlambat)';
        if (aDone != bDone) return aDone ? 1 : -1;
        final aDate = TaskModel.parseIndonesianDate(a.deadline);
        final bDate = TaskModel.parseIndonesianDate(b.deadline);
        if (aDate != null && bDate != null) {
          return aDate.compareTo(bDate);
        }
        return 0;
      });

    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final bottomPadding = bottomInset > 0 ? bottomInset + 4 : 24.0;

    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(24, 20, 24, bottomPadding),
      child: ResponsiveContainer(
        maxWidth: 760,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Bar
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'TugasKu',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.4,
                  ),
                ),
                NotificationBellButton(role: activeRole),
              ],
            ),

            const SizedBox(height: 18),

            // Hero Welcome Card (Material 3 Tonal Container ala F-Droid)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppPalette.isDark
                    ? const Color(0xFF1E3A8A)
                    : const Color(0xFFDCE8FD),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _timeGreeting(),
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppPalette.isDark
                          ? const Color(0xFFBFDBFE)
                          : AppPalette.oceanDeep,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Halo, $displayName',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isSiswa
                        ? 'Pantau tenggat waktu dan selesaikan tugasmu tepat waktu.'
                        : 'Kelola mata pelajaran, tugas, dan nilai siswa dengan mudah.',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      height: 1.4,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 18),
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: progressRatio),
                    duration: const Duration(milliseconds: 550),
                    curve: Curves.easeOutCubic,
                    builder: (context, animatedRatio, _) {
                      final animatedPercent = (animatedRatio * 100).round();
                      return Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                isSiswa
                                    ? 'Progres Penyelesaian'
                                    : 'Tugas Selesai',
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              Text(
                                '$animatedPercent% ($selesaiCount/$totalTugas)',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppPalette.isDark
                                      ? const Color(0xFF93C5FD)
                                      : AppPalette.royalBlue,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: animatedRatio,
                              minHeight: 7,
                              backgroundColor: AppPalette.isDark
                                  ? Colors.white.withValues(alpha: 0.16)
                                  : Colors.white.withValues(alpha: 0.75),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                AppPalette.isDark
                                    ? const Color(0xFF60A5FA)
                                    : AppPalette.royalBlue,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Quick Actions
            if (isSiswa)
              _buildQuickActionCard(
                context: context,
                icon: Icons.vpn_key_rounded,
                title: 'Gabung Kelas Baru',
                subtitle: 'Masukkan kode mata pelajaran dari guru',
                gradient: AppPalette.cyanGradient,
                onTap: () => _openTabOrPush(
                  context,
                  2,
                  SubjectScreen(role: activeRole),
                ),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: _buildCompactActionBtn(
                      icon: Icons.add_business_rounded,
                      label: 'Buat Kelas',
                      gradient: AppPalette.cyanGradient,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const SubjectFormScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildCompactActionBtn(
                      icon: Icons.post_add_rounded,
                      label: 'Buat Tugas',
                      gradient: AppPalette.emeraldGradient,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const TaskFormScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),

            const SizedBox(height: 20),

            // Strip Statistik Tonal Tunggal (tanpa 3 kotak border terpisah)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
              decoration: BoxDecoration(
                color: AppPalette.cardSurface,
                borderRadius: BorderRadius.circular(18),
              ),
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    Expanded(
                      child: _buildStatCard(
                        icon: Icons.assignment_outlined,
                        count: totalTugas,
                        label: 'Total Tugas',
                        accentColor: AppPalette.royalBlue,
                        gradient: AppPalette.buttonGradient,
                        onTap: () => _openTabOrPush(
                          context,
                          1,
                          TaskListScreen(role: activeRole),
                        ),
                      ),
                    ),
                    VerticalDivider(
                      width: 1,
                      thickness: 1,
                      indent: 8,
                      endIndent: 8,
                      color: AppPalette.subtleBorder,
                    ),
                    Expanded(
                      child: _buildStatCard(
                        icon: Icons.hourglass_bottom_rounded,
                        count: belumSelesaiCount,
                        label: isSiswa ? 'Belum' : 'Berjalan',
                        accentColor: AppPalette.amber,
                        gradient: AppPalette.amberGradient,
                        onTap: () => _openTabOrPush(
                          context,
                          1,
                          TaskListScreen(role: activeRole),
                        ),
                      ),
                    ),
                    VerticalDivider(
                      width: 1,
                      thickness: 1,
                      indent: 8,
                      endIndent: 8,
                      color: AppPalette.subtleBorder,
                    ),
                    Expanded(
                      child: _buildStatCard(
                        icon: Icons.check_circle_outline_rounded,
                        count: selesaiCount,
                        label: 'Selesai',
                        accentColor: AppPalette.emerald,
                        gradient: AppPalette.emeraldGradient,
                        onTap: () => _openTabOrPush(
                          context,
                          3,
                          TaskListScreen(role: activeRole),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 28),

            // Section Header Tugas Terdekat
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Tugas Terdekat',
                  style: GoogleFonts.outfit(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                TactileTap(
                  semanticLabel: 'Lihat Semua Tugas',
                  onTap: () => _openTabOrPush(
                    context,
                    1,
                    TaskListScreen(role: activeRole),
                  ),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 36),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: AppPalette.royalBlue.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Lihat Semua',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppPalette.isDark
                            ? const Color(0xFFA5B4FC)
                            : AppPalette.indigo,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            if (isLoading)
              const ShimmerListPlaceholder(
                itemCount: 3,
                shrinkWrap: true,
                padding: EdgeInsets.zero,
              )
            else if (hasError)
              AppEmptyState(
                icon: Icons.cloud_off_rounded,
                title: 'Gagal Memuat Tugas',
                subtitle:
                    'Periksa koneksi internet Anda lalu buka ulang halaman ini.',
                iconGradient: AppPalette.roseGradient,
                glowColor: AppPalette.rose,
              )
            else if (priorityTasks.isEmpty)
              AppEmptyState(
                icon: Icons.task_alt_rounded,
                title: isSiswa ? 'Belum Ada Tugas' : 'Belum Ada Tugas Dibuat',
                subtitle: isSiswa
                    ? 'Masuk ke menu Pelajaran lalu tekan Gabung Kelas menggunakan kode dari guru.'
                    : 'Buat kelas terlebih dahulu atau langsung tambahkan tugas untuk siswa.',
                actionLabel: isSiswa ? 'Buka Pelajaran' : 'Buat Tugas Baru',
                actionIcon: isSiswa
                    ? Icons.menu_book_rounded
                    : Icons.post_add_rounded,
                onAction: () {
                  if (isSiswa) {
                    _openTabOrPush(
                      context,
                      2,
                      SubjectScreen(role: activeRole),
                    );
                  } else {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const TaskFormScreen(),
                      ),
                    );
                  }
                },
              )
            else
              ...priorityTasks.take(5).map(
                    (task) => TaskCard(
                      task: task,
                      role: activeRole,
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required Gradient gradient,
    required VoidCallback onTap,
  }) {
    return TactileTap(
      semanticLabel: title,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppPalette.cardSurface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppPalette.royalBlue.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppPalette.royalBlue, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded,
                size: 20, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactActionBtn({
    required IconData icon,
    required String label,
    required Gradient gradient,
    required VoidCallback onTap,
  }) {
    final accent = gradient.colors.first;
    return TactileTap(
      semanticLabel: label,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 50),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
        decoration: BoxDecoration(
          color: AppPalette.cardSurfaceAlt,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: accent, size: 19),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required int count,
    required String label,
    required Color accentColor,
    required Gradient gradient,
    required VoidCallback onTap,
  }) {
    return TactileTap(
      semanticLabel: '$label $count',
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: accentColor, size: 20),
            const SizedBox(height: 6),
            TweenAnimationBuilder<int>(
              tween: IntTween(begin: 0, end: count),
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) {
                return Text(
                  '$value',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                );
              },
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
