import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../theme/theme_manager.dart';
import '../../widgets/app_info_dialogs.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengaturan'),
        leading: IconButton(
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildSectionTitle(context, 'Tampilan'),
          ValueListenableBuilder<bool>(
            valueListenable: ThemeManager.isDarkMode,
            builder: (context, isDarkMode, _) {
              return Card(
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 12),
                color: scheme.surfaceContainerLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: SwitchListTile(
                  value: isDarkMode,
                  onChanged: (_) => ThemeManager.toggle(),
                  title: Text(
                    'Mode Gelap',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
                  ),
                  subtitle: Text(
                    'Gunakan tema gelap',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  secondary: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.dark_mode_outlined,
                      color: scheme.onPrimaryContainer,
                      size: 20,
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          _buildSectionTitle(context, 'Akun & Lainnya'),
          _buildListTile(
            context,
            title: 'Bahasa',
            subtitle: 'Indonesia',
            icon: Icons.language,
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Saat ini hanya mendukung Bahasa Indonesia'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
          ),
          _buildListTile(
            context,
            title: 'Bantuan',
            subtitle: 'Panduan penggunaan & kontak',
            icon: Icons.help_outline,
            onTap: () => AppInfoDialogs.showHelpDialog(context),
          ),
          _buildListTile(
            context,
            title: 'Tentang Aplikasi',
            subtitle: 'Versi 1.0.0 • TugasKu',
            icon: Icons.info_outline,
            onTap: () => AppInfoDialogs.showAboutAppDialog(context),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 4),
      child: Text(
        title,
        style: GoogleFonts.inter(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: scheme.primary,
        ),
      ),
    );
  }

  Widget _buildListTile(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
        subtitle: Text(
          subtitle,
          style: GoogleFonts.inter(
            fontSize: 13,
            color: scheme.onSurfaceVariant,
          ),
        ),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: scheme.onPrimaryContainer, size: 20),
        ),
        trailing: Icon(
          Icons.chevron_right,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
