import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../helpers/session_helper.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_palette.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/responsive_container.dart';
import '../login/login_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeIn;
  late final Animation<Offset> _slideUp;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );
    _fadeIn = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _slideUp = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finishOnboarding() async {
    await SessionHelper.setOnboardingSeen(true);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 320),
        pageBuilder: (_, _, _) => const LoginScreen(),
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            ),
            child: child,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppPalette.isDark;

    return Scaffold(
      backgroundColor: AppPalette.canvasBg,
      body: SafeArea(
        child: ResponsiveContainer(
          maxWidth: 520,
          child: FadeTransition(
            opacity: _fadeIn,
            child: SlideTransition(
              position: _slideUp,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(28, 36, 28, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF1E3A8A)
                                  : const Color(0xFFDBEAFE),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            padding: const EdgeInsets.all(10),
                            child: Image.asset(
                              'assets/images/logo.png',
                              fit: BoxFit.contain,
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            'Selamat datang di TugasKu',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                              height: 1.2,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Kelola tugas sekolah, tenggat waktu, dan penilaian dalam satu tempat yang rapi.',
                            style: GoogleFonts.inter(
                              fontSize: 15,
                              color: AppColors.textSecondary,
                              height: 1.55,
                            ),
                          ),
                          const SizedBox(height: 32),
                          _buildFeatureRow(
                            icon: Icons.assignment_turned_in_rounded,
                            iconColor: isDark
                                ? const Color(0xFF93C5FD)
                                : AppPalette.royalBlue,
                            tonalBg: isDark
                                ? const Color(0xFF1E3A8A).withValues(alpha: 0.55)
                                : const Color(0xFFDBEAFE),
                            title: 'Atur Tugas dengan Mudah',
                            description:
                                'Semua tugas dari berbagai mata pelajaran tersusun rapi berdasarkan tenggat.',
                          ),
                          const SizedBox(height: 22),
                          _buildFeatureRow(
                            icon: Icons.notifications_active_rounded,
                            iconColor: isDark
                                ? const Color(0xFFFCD34D)
                                : AppPalette.amber,
                            tonalBg: isDark
                                ? const Color(0xFF78350F).withValues(alpha: 0.45)
                                : const Color(0xFFFEF3C7),
                            title: 'Pengingat Otomatis',
                            description:
                                'Pantau tugas yang mendekati tenggat agar tidak ada yang terlewat.',
                          ),
                          const SizedBox(height: 22),
                          _buildFeatureRow(
                            icon: Icons.bar_chart_rounded,
                            iconColor: isDark
                                ? const Color(0xFF6EE7B7)
                                : AppPalette.emerald,
                            tonalBg: isDark
                                ? const Color(0xFF064E3B).withValues(alpha: 0.55)
                                : const Color(0xFFD1FAE5),
                            title: 'Pantau Progres Belajar',
                            description:
                                'Lihat status pengumpulan, catatan guru, dan rekap nilai secara langsung.',
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(28, 8, 28, 28),
                    child: PrimaryButton(
                      text: 'MULAI SEKARANG',
                      onPressed: _finishOnboarding,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureRow({
    required IconData icon,
    required Color iconColor,
    required Color tonalBg,
    required String title,
    required String description,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: tonalBg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 22, color: iconColor),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                description,
                style: GoogleFonts.inter(
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
