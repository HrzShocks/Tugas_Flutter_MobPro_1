import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/task_model.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_palette.dart';
import '../../widgets/task_card.dart';
import '../notification/notification_screen.dart';
import '../subject/subject_screen.dart';
import '../subject_form/subject_form_screen.dart';
import '../task_form/task_form_screen.dart';
import '../task_list/task_list_screen.dart';

class DashboardScreen extends StatelessWidget {
  final String? role;
  const DashboardScreen({super.key, this.role});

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
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('tugas')
          .where('guru_id', isEqualTo: guruId)
          .snapshots(),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? [];
        final tasks = docs
            .map((doc) => TaskModel.fromFirestore(
                doc.data() as Map<String, dynamic>, doc.id))
            .toList();

        return _buildDashboardContent(
          context: context,
          displayName: displayName,
          activeRole: activeRole,
          isSiswa: false,
          tasks: tasks,
          isLoading: snapshot.connectionState == ConnectionState.waiting,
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
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('mata_pelajaran')
          .where('siswa_ids', arrayContains: siswaId)
          .snapshots(),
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

        final mapelDocs = mapelSnap.data?.docs ?? [];
        if (mapelDocs.isEmpty) {
          return _buildDashboardContent(
            context: context,
            displayName: displayName,
            activeRole: activeRole,
            isSiswa: true,
            tasks: [],
            isLoading: false,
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
            .where((k) => k.isNotEmpty)
            .toSet()
            .take(30)
            .toList();

        if (kodeMapelList.isEmpty) {
          return _buildDashboardContent(
            context: context,
            displayName: displayName,
            activeRole: activeRole,
            isSiswa: true,
            tasks: [],
            isLoading: false,
          );
        }

        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('tugas')
              .where('mapel_id', whereIn: kodeMapelList)
              .snapshots(),
          builder: (context, tugasSnap) {
            final tugasDocs = tugasSnap.data?.docs ?? [];

            return StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('pengumpulan_tugas')
                  .where('siswa_id', isEqualTo: siswaId)
                  .snapshots(),
              builder: (context, subSnap) {
                final submittedIds = <String>{};
                for (final doc in (subSnap.data?.docs ?? [])) {
                  final data = doc.data() as Map<String, dynamic>;
                  final tId = data['tugas_id']?.toString() ?? '';
                  if (tId.isNotEmpty) submittedIds.add(tId);
                }

                final tasks = tugasDocs.map((doc) {
                  final task = TaskModel.fromFirestore(
                      doc.data() as Map<String, dynamic>, doc.id);
                  if (submittedIds.contains(doc.id) ||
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

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppPalette.indigo.withValues(alpha: 0.16),
                      AppPalette.violet.withValues(alpha: 0.16),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppPalette.indigo.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isSiswa
                          ? Icons.school_rounded
                          : Icons.workspace_premium_rounded,
                      size: 15,
                      color: AppPalette.isDark
                          ? const Color(0xFFA5B4FC)
                          : AppPalette.indigo,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Mode $activeRole',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppPalette.isDark
                            ? const Color(0xFFA5B4FC)
                            : AppPalette.indigo,
                      ),
                    ),
                  ],
                ),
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
                            NotificationScreen(role: activeRole),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // Hero Welcome Banner dengan Ornamen Cahaya
          ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: AppPalette.primaryGradient,
                boxShadow: AppPalette.glowShadow(AppPalette.indigo),
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: -30,
                    top: -30,
                    child: Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.10),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 40,
                    bottom: -45,
                    child: Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppPalette.cyan.withValues(alpha: 0.22),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Halo, $displayName 👋',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.outfit(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isSiswa
                              ? 'Pantau tenggat waktu dan selesaikan tugasmu tepat waktu.'
                              : 'Kelola mata pelajaran, tugas, dan nilai siswa dengan mudah.',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: Colors.white.withValues(alpha: 0.9),
                          ),
                        ),
                        const SizedBox(height: 20),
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
                                color: Colors.white.withValues(alpha: 0.92),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '$progressPercent% ($selesaiCount/$totalTugas)',
                                style: GoogleFonts.outfit(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: LinearProgressIndicator(
                            value: progressRatio,
                            minHeight: 8,
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.22),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                                Color(0xFF67E8F9)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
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
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => SubjectScreen(role: activeRole),
                  ),
                );
              },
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

          // 3 Kartu Statistik dengan Identitas Warna Berbeda
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  icon: Icons.assignment_rounded,
                  count: totalTugas.toString(),
                  label: 'Total Tugas',
                  accentColor: AppPalette.indigo,
                  gradient: AppPalette.buttonGradient,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  icon: Icons.hourglass_bottom_rounded,
                  count: belumSelesaiCount.toString(),
                  label: isSiswa ? 'Belum' : 'Berjalan',
                  accentColor: AppPalette.amber,
                  gradient: AppPalette.amberGradient,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  icon: Icons.check_circle_rounded,
                  count: selesaiCount.toString(),
                  label: 'Selesai',
                  accentColor: AppPalette.emerald,
                  gradient: AppPalette.emeraldGradient,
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
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => TaskListScreen(role: activeRole),
                    ),
                  );
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppPalette.indigo.withValues(alpha: 0.14),
                        AppPalette.violet.withValues(alpha: 0.14),
                      ],
                    ),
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
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (priorityTasks.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: AppPalette.cardSurface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppPalette.subtleBorder),
                boxShadow: AppPalette.cardShadow,
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      gradient: AppPalette.buttonGradient,
                      shape: BoxShape.circle,
                      boxShadow: AppPalette.glowShadow(AppPalette.indigo),
                    ),
                    child: const Icon(
                      Icons.task_alt_rounded,
                      size: 30,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    isSiswa ? 'Belum Ada Tugas' : 'Belum Ada Tugas Dibuat',
                    style: GoogleFonts.outfit(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isSiswa
                        ? 'Masuk ke menu Pelajaran lalu tekan Gabung Kelas menggunakan kode dari guru.'
                        : 'Tekan tombol Buat Kelas terlebih dahulu, lalu tambahkan tugas untuk siswa.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppPalette.cardSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppPalette.subtleBorder),
          boxShadow: AppPalette.cardShadow,
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: gradient,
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
                      fontWeight: FontWeight.bold,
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
            Icon(Icons.arrow_forward_ios_rounded,
                size: 16, color: AppColors.textSecondary),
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        decoration: BoxDecoration(
          color: AppPalette.cardSurface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppPalette.subtleBorder),
          boxShadow: AppPalette.cardShadow,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                gradient: gradient,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: Colors.white, size: 17),
            ),
            const SizedBox(width: 10),
            Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String count,
    required String label,
    required Color accentColor,
    required Gradient gradient,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppPalette.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accentColor.withValues(alpha: 0.25)),
        boxShadow: AppPalette.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              gradient: gradient,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: Colors.white, size: 19),
          ),
          const SizedBox(height: 12),
          Text(
            count,
            style: GoogleFonts.outfit(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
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
    );
  }
}