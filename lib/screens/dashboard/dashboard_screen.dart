import 'dart:ui';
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
            // Top Bar (Liquid Glass Pill + Bell)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                GlassSurface(
                  useBlur: true,
                  borderRadius: 24,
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
                        size: 15,
                        color: isDark
                            ? const Color(0xFF7DD3FC)
                            : AppPalette.oceanDeep,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        'Mode $activeRole',
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? const Color(0xFF7DD3FC)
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

            // Hero Liquid Glass Banner
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                gradient: AppPalette.primaryGradient,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.34),
                  width: 1.2,
                ),
                boxShadow: AppPalette.glowShadow(AppPalette.oceanBright),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(27),
                child: Stack(
                  children: [
                    // Specular top glass sheen
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: 44,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.white.withValues(alpha: 0.24),
                              Colors.transparent,
                            ],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: -32,
                      top: -32,
                      child: Container(
                        width: 150,
                        height: 150,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.12),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 44,
                      bottom: -48,
                      child: Container(
                        width: 115,
                        height: 115,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF67E8F9).withValues(alpha: 0.22),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _timeGreeting(),
                            style: GoogleFonts.inter(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.3,
                              color: Colors.white.withValues(alpha: 0.88),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Halo, $displayName',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.outfit(
                              fontSize: 25,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.4,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            isSiswa
                                ? 'Pantau tenggat waktu dan selesaikan tugasmu tepat waktu.'
                                : 'Kelola mata pelajaran, tugas, dan nilai siswa dengan mudah.',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              height: 1.45,
                              color: Colors.white.withValues(alpha: 0.90),
                            ),
                          ),
                          const SizedBox(height: 20),
                          TweenAnimationBuilder<double>(
                            tween: Tween<double>(end: progressRatio),
                            duration: const Duration(milliseconds: 650),
                            curve: Curves.easeOutCubic,
                            builder: (context, animatedRatio, _) {
                              final animatedPercent =
                                  (animatedRatio * 100).round();
                              return ClipRRect(
                                borderRadius: BorderRadius.circular(18),
                                child: BackdropFilter(
                                  filter:
                                      ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                                  child: Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.white.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(
                                        color: Colors.white
                                            .withValues(alpha: 0.24),
                                      ),
                                    ),
                                    child: Column(
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              isSiswa
                                                  ? 'Progres Penyelesaian'
                                                  : 'Tugas Selesai',
                                              style: GoogleFonts.inter(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: Colors.white
                                                    .withValues(alpha: 0.94),
                                              ),
                                            ),
                                            Text(
                                              '$animatedPercent% ($selesaiCount/$totalTugas)',
                                              style: GoogleFonts.outfit(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700,
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures()
                                                ],
                                                color: Colors.white,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 10),
                                        ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(99),
                                          child: LinearProgressIndicator(
                                            value: animatedRatio,
                                            minHeight: 8,
                                            backgroundColor: Colors.white
                                                .withValues(alpha: 0.22),
                                            valueColor:
                                                const AlwaysStoppedAnimation<
                                                    Color>(Color(0xFFBAE6FD)),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 18),

            // Quick Actions (Glass Surface)
            if (isSiswa)
              _buildQuickActionCard(
                context: context,
                icon: Icons.vpn_key_rounded,
                title: 'Gabung Kelas Baru',
                subtitle: 'Masukkan kode mata pelajaran dari guru',
                accent: AppPalette.cyan,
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
                      accent: AppPalette.emerald,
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

            // Bento Glass Stat Grid (3 Kartu Statistik)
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
                    icon: Icons.hourglass_bottom_rounded,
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
                    icon: Icons.check_circle_rounded,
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

            const SizedBox(height: 28),

            // Section Header Tugas Prioritas
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Tugas Prioritas',
                  style: GoogleFonts.outfit(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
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
                    borderRadius: 16,
                    tintColor: AppPalette.oceanBright,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    child: Text(
                      'Lihat Semua',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? const Color(0xFF7DD3FC)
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
        borderRadius: 22,
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: AppPalette.isDark ? 0.24 : 0.14),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: accent.withValues(alpha: 0.24)),
              ),
              child: Icon(icon, color: accent, size: 22),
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
                      fontWeight: FontWeight.w700,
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
              Icons.chevron_right_rounded,
              size: 20,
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
        borderRadius: 20,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: AppPalette.isDark ? 0.24 : 0.14),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: accent, size: 18),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(
                  fontSize: 15,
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
    required VoidCallback onTap,
  }) {
    return TactileTap(
      semanticLabel: '$label $count',
      onTap: onTap,
      child: GlassSurface(
        tintColor: accentColor,
        borderRadius: 22,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: accentColor.withValues(
                  alpha: AppPalette.isDark ? 0.24 : 0.14,
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: accentColor.withValues(alpha: 0.22),
                ),
              ),
              child: Icon(icon, color: accentColor, size: 19),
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
                    fontWeight: FontWeight.w700,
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
