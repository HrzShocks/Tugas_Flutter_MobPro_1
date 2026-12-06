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
import '../../theme/theme_manager.dart';
import '../../utils/app_colors.dart';
import '../../utils/status_helpers.dart';
import '../../widgets/app_info_dialogs.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/neo_card.dart';
import '../../widgets/responsive_container.dart';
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
                        icon: Icons.person_outline,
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
              actions: [
                TextButton(
                  onPressed:
                      isSaving ? null : () => Navigator.pop(dialogContext),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;
                          setDialogState(() => isSaving = true);

                          try {
                            await AuthService().updateUserProfile(
                              uid: uid,
                              namaLengkap: nameController.text,
                              nomorInduk: idController.text,
                              sekolah: schoolController.text,
                              jurusan: majorController.text,
                            );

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
                  child: Text(isSaving ? 'Menyimpan...' : 'Simpan'),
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

    return StreamBuilder<Map<String, dynamic>>(
      stream: AuthService().watchUserProfileMap(currentUid),
      builder: (context, userSnapshot) {
        final userData = userSnapshot.data ?? const <String, dynamic>{};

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

        final scheme = Theme.of(context).colorScheme;
        return Scaffold(
          backgroundColor: scheme.surface,
          appBar: AppBar(
            title: const Text('Profil Saya'),
            actions: [
              IconButton(
                tooltip: 'Edit Profil',
                icon: const Icon(Icons.edit_outlined),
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
          body: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
            child: ResponsiveContainer(
              maxWidth: 760,
              child: Column(
                children: [
                  // Profile Header M3
                  Center(
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 46,
                          backgroundColor: scheme.primaryContainer,
                          foregroundColor: scheme.onPrimaryContainer,
                          child: Icon(
                            isSiswa
                                ? Icons.person_outline
                                : Icons.badge_outlined,
                            size: 42,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          name,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 23,
                            fontWeight: FontWeight.w800,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.secondaryContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            widget.role,
                            style: GoogleFonts.inter(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: scheme.onSecondaryContainer,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (idInfo.isNotEmpty)
                          Text(
                            idInfo,
                            style: GoogleFonts.inter(
                              fontSize: 13.5,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        const SizedBox(height: 3),
                        Text(
                          sekolah,
                          style: GoogleFonts.inter(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: scheme.onSurface,
                          ),
                        ),
                        if (jurusan.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            jurusan,
                            style: GoogleFonts.inter(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: scheme.primary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Stats Real-Time dari Firestore
                  isSiswa
                      ? _buildSiswaStatsCard(currentUid)
                      : _buildGuruStatsCard(currentUid),

                  const SizedBox(height: 28),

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
                  const SizedBox(height: 20),

                  // Section: Akun & Lainnya
                  _buildSectionTitle('Lainnya'),
                  _buildMenuTile(
                    title: 'Bahasa',
                    subtitle: 'Indonesia',
                    icon: Icons.language,
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                              'Saat ini hanya mendukung Bahasa Indonesia'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                  ),
                  _buildMenuTile(
                    title: 'Bantuan',
                    subtitle: 'Panduan penggunaan & kontak',
                    icon: Icons.help_outline,
                    onTap: () => AppInfoDialogs.showHelpDialog(context),
                  ),
                  _buildMenuTile(
                    title: 'Tentang Aplikasi',
                    subtitle: 'Versi 1.0.0 • TugasKu',
                    icon: Icons.info_outline,
                    onTap: () => AppInfoDialogs.showAboutAppDialog(context),
                  ),

                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton.tonalIcon(
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (dialogContext) => AlertDialog(
                            title: const Text('Konfirmasi'),
                            content: const Text(
                              'Apakah Anda yakin ingin keluar dari aplikasi?',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(dialogContext),
                                child: const Text('Batal'),
                              ),
                              FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: scheme.error,
                                  foregroundColor: scheme.onError,
                                ),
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
                                child: const Text('Keluar'),
                              ),
                            ],
                          ),
                        );
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: scheme.errorContainer,
                        foregroundColor: scheme.onErrorContainer,
                        shape: const StadiumBorder(),
                      ),
                      icon: const Icon(Icons.logout),
                      label: const Text('KELUAR'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildGuruStatsCard(String guruId) {
    return StreamBuilder<List<TaskModel>>(
      stream: TaskService().watchTasksByGuru(guruId),
      builder: (context, snapshot) {
        final tasks = snapshot.data ?? [];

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
    return StreamBuilder<List<MapelModel>>(
      stream: MapelService().getMapelSiswa(siswaId),
      builder: (context, mapelSnap) {
        final mapelList = mapelSnap.data ?? [];
        if (mapelList.isEmpty) {
          return _renderStatsCard(0, 0, 0);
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
    final scheme = Theme.of(context).colorScheme;
    return NeoCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: EdgeInsets.zero,
      child: SwitchListTile(
        value: value,
        onChanged: (val) {
          HapticFeedback.lightImpact();
          onChanged(val);
        },
        title: Text(
          title,
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w600,
            color: scheme.onSurface,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: GoogleFonts.inter(
            fontSize: 13,
            color: scheme.onSurfaceVariant,
          ),
        ),
        secondary: Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: scheme.onPrimaryContainer, size: 20),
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
    final scheme = Theme.of(context).colorScheme;
    return NeoCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: EdgeInsets.zero,
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        onTap: onTap,
        title: Text(
          title,
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w600,
            color: scheme.onSurface,
          ),
        ),
        subtitle: subtitle != null
            ? Text(
                subtitle,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  color: scheme.onSurfaceVariant,
                ),
              )
            : null,
        leading: Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: scheme.onPrimaryContainer, size: 20),
        ),
        trailing: Icon(
          Icons.chevron_right,
          size: 20,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}