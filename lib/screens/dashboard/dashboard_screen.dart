import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/task_model.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/task_card.dart';
import '../notification/notification_screen.dart';
import '../task_list/task_list_screen.dart';

class DashboardScreen extends StatelessWidget {
  final String? role;
  const DashboardScreen({super.key, this.role});

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final currentUid = currentUser?.uid ?? '';

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: FutureBuilder<UserModel?>(
          future: AuthService().getCurrentUserProfile(),
          builder: (context, userSnapshot) {
            final userProfile = userSnapshot.data;
            final displayName = (userProfile != null &&
                    userProfile.namaLengkap.isNotEmpty)
                ? userProfile.namaLengkap
                : (currentUser?.displayName ?? 'Pengguna');

            // Tentukan role aktif dari parameter atau dari profil Firestore
            final activeRole = role ??
                (userProfile?.role.toLowerCase() == 'guru' ? 'Guru' : 'Siswa');
            final isSiswa = activeRole == 'Siswa';

            return isSiswa
                ? _buildSiswaDashboard(
                    context, currentUid, displayName, activeRole)
                : _buildGuruDashboard(
                    context, currentUid, displayName, activeRole);
          },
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

        final kodeMapelList = mapelDocs.map((doc) => doc.id).toList();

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

    // Prioritaskan tugas dengan prioritas Tinggi atau yang belum selesai
    final priorityTasks = [...tasks]..sort((a, b) {
        if (a.priority == 'Tinggi' && b.priority != 'Tinggi') return -1;
        if (a.priority != 'Tinggi' && b.priority == 'Tinggi') return 1;
        return 0;
      });

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Nama User dari Firebase
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Halo, $displayName 👋',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isSiswa
                          ? 'Siap menyelesaikan tugas hari ini?'
                          : 'Pantau progres kelas dan tugas siswa',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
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
                          NotificationScreen(role: activeRole),
                    ),
                  );
                },
              ),
            ],
          ),

          const SizedBox(height: 24),

          // 3 Kartu Statistik Ringkasan
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  icon: Icons.assignment_rounded,
                  count: totalTugas.toString(),
                  label: 'Total Tugas',
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  icon: Icons.hourglass_bottom_rounded,
                  count: belumSelesaiCount.toString(),
                  label: 'Belum Selesai',
                  color: const Color(0xFFF59E0B),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  icon: Icons.check_circle_rounded,
                  count: selesaiCount.toString(),
                  label: 'Selesai',
                  color: AppColors.statusSelesai,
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
                child: Text(
                  'Lihat Semua',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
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
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                isSiswa
                    ? 'Belum ada tugas. Masuk ke menu Pelajaran lalu gabung kelas menggunakan kode dari guru.'
                    : 'Belum ada tugas yang dibuat. Tambahkan mata pelajaran dan tugas terlebih dahulu.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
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

  Widget _buildStatCard({
    required IconData icon,
    required String count,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.25),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.white, size: 22),
          const SizedBox(height: 12),
          Text(
            count,
            style: GoogleFonts.outfit(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
        ],
      ),
    );
  }
}