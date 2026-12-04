import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/task_model.dart';
import '../../services/auth_service.dart';
import '../../theme/theme_manager.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_palette.dart';
import '../../utils/status_helpers.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/neo_card.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/responsive_container.dart';
import '../../widgets/tactile_tap.dart';
import '../login/login_screen.dart';

class ProfileScreen extends StatefulWidget {
  final String role;
  const ProfileScreen({super.key, required this.role});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  void _showEditProfileDialog({
    required String uid,
    required String currentName,
    required String currentNomorInduk,
    required String currentSekolah,
    required String currentJurusan,
    required bool isSiswa,
  }) {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: currentName);
    final idController = TextEditingController(text: currentNomorInduk);
    final schoolController = TextEditingController(text: currentSekolah);
    final majorController = TextEditingController(text: currentJurusan);
    bool isSaving = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (modalContext, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              title: Text(
                'Edit Profil',
                style: GoogleFonts.outfit(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CustomTextField(
                        controller: nameController,
                        label: 'Nama Lengkap',
                        hint: 'Masukkan nama lengkap',
                        icon: Icons.person_outline_rounded,
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Nama tidak boleh kosong';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      CustomTextField(
                        controller: idController,
                        label: isSiswa ? 'NISN' : 'NIP / NUPTK',
                        hint: isSiswa
                            ? 'Contoh: 0041234567'
                            : 'Contoh: 198501012010011001',
                        icon: Icons.badge_outlined,
                      ),
                      const SizedBox(height: 14),
                      CustomTextField(
                        controller: schoolController,
                        label: 'Sekolah / Instansi',
                        hint: 'Contoh: SMA Negeri 1 Jakarta',
                        icon: Icons.account_balance_outlined,
                      ),
                      const SizedBox(height: 14),
                      CustomTextField(
                        controller: majorController,
                        label: isSiswa ? 'Jurusan' : 'Bidang Studi',
                        hint: isSiswa ? 'Contoh: MIPA' : 'Contoh: Matematika',
                        icon: Icons.school_outlined,
                      ),
                    ],
                  ),
                ),
              ),
              actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              actions: [
                TextButton(
                  onPressed:
                      isSaving ? null : () => Navigator.pop(dialogContext),
                  child: Text(
                    'BATAL',
                    style: GoogleFonts.outfit(
                      fontWeight: FontWeight.bold,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;
                          setDialogState(() => isSaving = true);

                          try {
                            await FirebaseFirestore.instance
                                .collection('users')
                                .doc(uid)
                                .set({
                              'nama_lengkap': nameController.text.trim(),
                              'nomor_induk': idController.text.trim(),
                              'sekolah': schoolController.text.trim(),
                              'jurusan': majorController.text.trim(),
                            }, SetOptions(merge: true));

                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext);
                            }
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Profil berhasil diperbarui',
                                  style: GoogleFonts.inter(
                                      fontWeight: FontWeight.w500),
                                ),
                                backgroundColor: AppColors.statusSelesai,
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          } catch (e) {
                            if (modalContext.mounted) {
                              setDialogState(() => isSaving = false);
                            }
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Gagal menyimpan profil: $e'),
                                backgroundColor: AppColors.statusBelum,
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                  ),
                  child: Text(
                    isSaving ? 'MENYIMPAN...' : 'SIMPAN',
                    style: GoogleFonts.outfit(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    ).whenComplete(() {
      nameController.dispose();
      idController.dispose();
      schoolController.dispose();
      majorController.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isSiswa = widget.role == 'Siswa';
    final currentUser = FirebaseAuth.instance.currentUser;
    final currentUid = currentUser?.uid ?? '';

    return StreamBuilder<DocumentSnapshot>(
      stream: currentUid.isEmpty
          ? const Stream.empty()
          : FirebaseFirestore.instance
              .collection('users')
              .doc(currentUid)
              .snapshots(),
      builder: (context, userSnapshot) {
        final userData =
            userSnapshot.data?.data() as Map<String, dynamic>? ?? {};

        final name = (userData['nama_lengkap']?.toString().isNotEmpty ?? false)
            ? userData['nama_lengkap'].toString()
            : (currentUser?.displayName ?? 'Pengguna');
        final email = (userData['email']?.toString().isNotEmpty ?? false)
            ? userData['email'].toString()
            : (currentUser?.email ?? '');
        final nomorInduk = userData['nomor_induk']?.toString() ?? '';
        final sekolah = (userData['sekolah']?.toString().isNotEmpty ?? false)
            ? userData['sekolah'].toString()
            : 'SMA Negeri 1 Jakarta';
        final jurusan = userData['jurusan']?.toString() ?? '';

        final idInfo = nomorInduk.isNotEmpty
            ? '${isSiswa ? 'NISN' : 'NIP'}: $nomorInduk'
            : email;

        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            title: const Text('Profil Saya'),
            actions: [
              IconButton(
                tooltip: 'Edit Profil',
                icon: const Icon(Icons.edit_rounded),
                onPressed: currentUid.isEmpty
                    ? null
                    : () => _showEditProfileDialog(
                          uid: currentUid,
                          currentName: name,
                          currentNomorInduk: nomorInduk,
                          currentSekolah: sekolah,
                          currentJurusan: jurusan,
                          isSiswa: isSiswa,
                        ),
              ),
            ],
          ),
          body: AppPalette.buildAuroraBackground(
            child: SafeArea(
              bottom: false,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 120),
                child: ResponsiveContainer(
                  maxWidth: 760,
                  child: Column(
                    children: [
                      // Profile Header
                      Center(
                        child: Column(
                          children: [
                            Container(
                              width: 100,
                              height: 100,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: AppPalette.primaryGradient,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.55),
                                  width: 2.5,
                                ),
                                boxShadow:
                                    AppPalette.glowShadow(AppPalette.indigo),
                              ),
                              child: Icon(
                                isSiswa
                                    ? Icons.face_rounded
                                    : Icons.workspace_premium_rounded,
                                size: 48,
                                color: Colors.white,
                              ),
                            ),
                      const SizedBox(height: 16),
                      Text(
                        name,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.outfit(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.secondary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          widget.role,
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.secondary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (idInfo.isNotEmpty)
                        Text(
                          idInfo,
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      const SizedBox(height: 4),
                      Text(
                        sekolah,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (jurusan.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          jurusan,
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 40),

                // Stats Real-Time dari Firestore
                isSiswa
                    ? _buildSiswaStatsCard(currentUid)
                    : _buildGuruStatsCard(currentUid),

                const SizedBox(height: 32),

                // Section: Tampilan
                _buildSectionTitle('Tampilan'),
                ValueListenableBuilder<bool>(
                  valueListenable: ThemeManager.isDarkMode,
                  builder: (context, isDarkMode, _) {
                    return _buildSwitchTile(
                      title: 'Mode Gelap',
                      subtitle: 'Gunakan tema gelap',
                      icon: Icons.dark_mode_outlined,
                      value: isDarkMode,
                      onChanged: (val) {
                        ThemeManager.toggle();
                      },
                    );
                  },
                ),
                const SizedBox(height: 24),

                // Section: Akun & Lainnya
                _buildSectionTitle('Lainnya'),
                _buildMenuTile(
                  title: 'Bahasa',
                  subtitle: 'Indonesia',
                  icon: Icons.language_rounded,
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content:
                            Text('Saat ini hanya mendukung Bahasa Indonesia'),
                      ),
                    );
                  },
                ),
                _buildMenuTile(
                  title: 'Bantuan',
                  subtitle: 'Pusat bantuan & FAQ',
                  icon: Icons.help_outline_rounded,
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        backgroundColor: AppColors.surface,
                        title: Text(
                          'Pusat Bantuan',
                          style: GoogleFonts.outfit(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        content: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Jika Anda mengalami kendala, silakan hubungi layanan bantuan kami:',
                              style: GoogleFonts.inter(
                                color: AppColors.textSecondary,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Icon(
                                  Icons.message_rounded,
                                  size: 20,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'WhatsApp: 0812-3456-7890',
                                  style: GoogleFonts.inter(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Icon(
                                  Icons.email_rounded,
                                  size: 20,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Email: support@bsi.ac.id',
                                  style: GoogleFonts.inter(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Icon(
                                  Icons.access_time_rounded,
                                  size: 20,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Senin - Jumat (08:00 - 17:00)',
                                  style: GoogleFonts.inter(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text(
                              'TUTUP',
                              style: GoogleFonts.outfit(
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                _buildMenuTile(
                  title: 'Tentang Aplikasi',
                  subtitle: 'Versi 1.0.0',
                  icon: Icons.info_outline_rounded,
                  onTap: () {
                    showAboutDialog(
                      context: context,
                      applicationName: 'TugasKu',
                      applicationVersion: '1.0.0',
                      applicationLegalese: '© 2026 SMA Negeri 1 Jakarta',
                    );
                  },
                ),

                const SizedBox(height: 32),
                PrimaryButton(
                  text: 'KELUAR',
                  icon: Icons.logout_rounded,
                  gradient: AppPalette.roseGradient,
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                        backgroundColor: AppColors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        title: Text(
                          'Konfirmasi',
                          style: GoogleFonts.outfit(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        content: Text(
                          'Apakah Anda yakin ingin keluar dari aplikasi?',
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        actionsPadding:
                            const EdgeInsets.fromLTRB(16, 0, 16, 20),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(dialogContext),
                            child: Text(
                              'BATAL',
                              style: GoogleFonts.outfit(
                                fontWeight: FontWeight.bold,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          ElevatedButton(
                            onPressed: () async {
                              Navigator.pop(dialogContext);
                              await AuthService().logout();
                              if (!context.mounted) return;
                              Navigator.pushAndRemoveUntil(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const LoginScreen(),
                                ),
                                (route) => false,
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.statusBelum,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 12,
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
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
      },
    );
  }

  Widget _buildGuruStatsCard(String guruId) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('tugas')
          .where('guru_id', isEqualTo: guruId)
          .snapshots(),
      builder: (context, snapshot) {
        final tasks = (snapshot.data?.docs ?? [])
            .map((doc) => TaskModel.fromFirestore(
                doc.data() as Map<String, dynamic>, doc.id))
            .toList();

        final totalTasks = tasks.length;
        final tepatWaktu = tasks.where((t) => t.status == 'Selesai').length;
        final terlambat = tasks
            .where((t) =>
                t.status == 'Selesai (Terlambat)' ||
                (t.status == 'Belum Dikerjakan' &&
                    StatusHelpers.isLate(t.deadline)))
            .length;

        return _renderStatsCard(totalTasks, tepatWaktu, terlambat);
      },
    );
  }

  Widget _buildSiswaStatsCard(String siswaId) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('mata_pelajaran')
          .where('siswa_ids', arrayContains: siswaId)
          .snapshots(),
      builder: (context, mapelSnap) {
        final mapelDocs = mapelSnap.data?.docs ?? [];
        if (mapelDocs.isEmpty) {
          return _renderStatsCard(0, 0, 0);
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
          return _renderStatsCard(0, 0, 0);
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

                final totalTasks = tasks.length;
                final tepatWaktu =
                    tasks.where((t) => t.status == 'Selesai').length;
                final terlambat = tasks
                    .where((t) =>
                        t.status == 'Selesai (Terlambat)' ||
                        (t.status == 'Belum Dikerjakan' &&
                            StatusHelpers.isLate(t.deadline)))
                    .length;

                return _renderStatsCard(totalTasks, tepatWaktu, terlambat);
              },
            );
          },
        );
      },
    );
  }

  Widget _renderStatsCard(int totalTasks, int tepatWaktu, int terlambat) {
    return NeoCard(
      padding: const EdgeInsets.all(24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem('Total', '$totalTasks', AppColors.primary),
          Container(width: 1, height: 40, color: AppColors.border),
          _buildStatItem(
            'Tepat Waktu',
            '$tepatWaktu',
            AppColors.statusSelesai,
          ),
          Container(width: 1, height: 40, color: AppColors.border),
          _buildStatItem(
            'Terlambat',
            '$terlambat',
            AppColors.statusBelum,
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: GoogleFonts.outfit(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 16),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          title,
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }

  Widget _buildSwitchTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppPalette.cardSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppPalette.subtleBorder),
        boxShadow: AppPalette.cardShadow,
      ),
      child: SwitchListTile(
        value: value,
        onChanged: (val) {
          HapticFeedback.lightImpact();
          onChanged(val);
        },
        activeThumbColor: AppPalette.electricBlue,
        title: Text(
          title,
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: GoogleFonts.inter(
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
        secondary: Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            gradient: AppPalette.buttonGradient,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: Colors.white, size: 19),
        ),
      ),
    );
  }

  Widget _buildMenuTile({
    required String title,
    String? subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TactileTap(
        semanticLabel: title,
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: AppPalette.cardSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppPalette.subtleBorder),
            boxShadow: AppPalette.cardShadow,
          ),
          child: ListTile(
            title: Text(
              title,
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            subtitle: subtitle != null
                ? Text(
                    subtitle,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  )
                : null,
            leading: Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: AppPalette.indigo.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: AppPalette.indigo, size: 20),
            ),
            trailing: Icon(
              Icons.arrow_forward_ios_rounded,
              size: 16,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}