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
import '../../widgets/glass_surface.dart';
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

  String _rankLabel(int percent) {
    if (percent >= 100) return 'Semua Tuntas';
    if (percent >= 70) return 'Hampir Selesai';
    if (percent >= 35) return 'On Track';
    return 'Ayo Mulai';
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
    final progressPercent = (progressRatio * 100).round();

    final priorityTasks = [...tasks]..sort((a, b) {
        if (a.status != 'Selesai' && b.status == 'Selesai') return -1;
        if (a.status == 'Selesai' && b.status != 'Selesai') return 1;
        if (a.priority == 'Tinggi' && b.priority != 'Tinggi') return -1;
        if (a.priority != 'Tinggi' && b.priority == 'Tinggi') return 1;
        return 0;
      });

    final isDark = AppPalette.isDark;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 120),
      child: ResponsiveContainer(
        maxWidth: 760,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Bar: Badge Role 3D + Lonceng
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                GlassSurface(
                  borderRadius: 18,
                  tintColor: AppPalette.oceanBright,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isSiswa
                            ? Icons.school_rounded
                            : Icons.workspace_premium_rounded,
                        size: 16,
                        color: AppPalette.oceanBright,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        'Mode $activeRole',
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: isDark
                              ? const Color(0xFF5EEAD4)
                              : AppPalette.oceanDeep,
                        ),
                      ),
                    ],
                  ),
                ),
                NotificationBellButton(role: activeRole),
              ],
            ),

            const SizedBox(height: 18),

            // Gamified 3D Emerald Quest Banner
            Container(
              decoration: BoxDecoration(
                color: AppPalette.oceanDeep,
                borderRadius: BorderRadius.circular(26),
              ),
              padding: const EdgeInsets.only(bottom: 5),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: AppPalette.primaryGradient,
                  borderRadius: BorderRadius.circular(25),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _timeGreeting(),
                            style: GoogleFonts.inter(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white.withValues(alpha: 0.90),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppPalette.amber,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.bolt_rounded,
                                  size: 14,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _rankLabel(progressPercent),
                                  style: GoogleFonts.outfit(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Halo, $displayName',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isSiswa
                            ? 'Selesaikan target tugasmu sebelum tenggat waktu!'
                            : 'Pantau kelas, tugas, dan nilai siswa secara real-time.',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          height: 1.4,
                          color: Colors.white.withValues(alpha: 0.92),
                        ),
                      ),
                      const SizedBox(height: 18),
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(end: progressRatio),
                        duration: const Duration(milliseconds: 650),
                        curve: Curves.easeOutCubic,
                        builder: (context, animatedRatio, _) {
                          final animatedPercent =
                              (animatedRatio * 100).round();
                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      isSiswa
                                          ? 'Target Tugas'
                                          : 'Tugas Selesai',
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                    Text(
                                      '$animatedPercent% ($selesaiCount/$totalTugas)',
                                      style: GoogleFonts.outfit(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures()
                                        ],
                                        color: const Color(0xFFFDE047),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(99),
                                  child: LinearProgressIndicator(
                                    value: animatedRatio,
                                    minHeight: 11,
                                    backgroundColor:
                                        Colors.white.withValues(alpha: 0.24),
                                    valueColor:
                                        const AlwaysStoppedAnimation<Color>(
                                      Color(0xFFFACC15),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 18),

            // Quick Actions (3D Tactile Cards)
            if (isSiswa)
              _buildQuickActionCard(
                context: context,
                icon: Icons.vpn_key_rounded,
                title: 'Gabung Kelas Baru',
                subtitle: 'Masukkan kode mata pelajaran dari guru',
                accent: AppPalette.amber,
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
                      accent: AppPalette.oceanBright,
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
                      accent: AppPalette.amber,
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

            const SizedBox(height: 18),

            // 3 Kartu Statistik 3D Tactile
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    icon: Icons.assignment_rounded,
                    count: totalTugas,
                    label: 'Total Tugas',
                    accentColor: AppPalette.oceanBright,
                    onTap: () => _openTabOrPush(
                      context,
                      1,
                      TaskListScreen(role: activeRole),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    icon: Icons.local_fire_department_rounded,
                    count: belumSelesaiCount,
                    label: isSiswa ? 'Belum' : 'Berjalan',
                    accentColor: AppPalette.amber,
                    onTap: () => _openTabOrPush(
                      context,
                      1,
                      TaskListScreen(role: activeRole),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    icon: Icons.emoji_events_rounded,
                    count: selesaiCount,
                    label: 'Selesai',
                    accentColor: AppPalette.emerald,
                    onTap: () => _openTabOrPush(
                      context,
                      3,
                      TaskListScreen(role: activeRole),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 26),

            // Section Header Tugas Prioritas
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Misi Tugas Prioritas',
                  style: GoogleFonts.outfit(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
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
                  child: GlassSurface(
                    borderRadius: 14,
                    tintColor: AppPalette.oceanBright,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    child: Text(
                      'Lihat Semua',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: isDark
                            ? const Color(0xFF5EEAD4)
                            : AppPalette.oceanDeep,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            if (isLoading)
              const ShimmerListPlaceholder(
                itemCount: 3,
                shrinkWrap: true,
                padding: EdgeInsets.zero,
              )
            else if (hasError)
              const AppEmptyState(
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
                iconGradient: AppPalette.ctaOrangeGradient,
                glowColor: AppPalette.amber,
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
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: priorityTasks.length > 5 ? 5 : priorityTasks.length,
                itemBuilder: (context, index) {
                  return TaskCard(
                    task: priorityTasks[index],
                    role: activeRole,
                  );
                },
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
    required Color accent,
    required VoidCallback onTap,
  }) {
    return TactileTap(
      semanticLabel: title,
      onTap: onTap,
      child: GlassSurface(
        tintColor: accent,
        borderRadius: 20,
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 16,
              color: AppColors.textLight,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactActionBtn({
    required IconData icon,
    required String label,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return TactileTap(
      semanticLabel: label,
      onTap: onTap,
      child: GlassSurface(
        tintColor: accent,
        borderRadius: 18,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: Colors.white, size: 17),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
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
    required VoidCallback onTap,
  }) {
    return TactileTap(
      semanticLabel: '$label $count',
      onTap: onTap,
      child: GlassSurface(
        tintColor: accentColor,
        borderRadius: 20,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: accentColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: Colors.white, size: 18),
            ),
            const SizedBox(height: 12),
            TweenAnimationBuilder<int>(
              tween: IntTween(begin: 0, end: count),
              duration: const Duration(milliseconds: 550),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) {
                return Text(
                  '$value',
                  style: GoogleFonts.outfit(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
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
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
