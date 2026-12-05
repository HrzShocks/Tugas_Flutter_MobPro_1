import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../helpers/session_helper.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_palette.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/responsive_container.dart';
import '../../widgets/tactile_tap.dart';
import '../login/login_screen.dart';

class _OnboardingSlide {
  final String title;
  final String description;
  final String badge;
  final IconData icon;
  final IconData accentIconTop;
  final IconData accentIconBottom;
  final LinearGradient gradient;
  final Color glowColor;

  const _OnboardingSlide({
    required this.title,
    required this.description,
    required this.badge,
    required this.icon,
    required this.accentIconTop,
    required this.accentIconBottom,
    required this.gradient,
    required this.glowColor,
  });
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  final PageController _pageController = PageController();
  late final AnimationController _entranceController;
  late final Animation<double> _heroScale;
  late final Animation<double> _contentOpacity;
  int _currentPage = 0;

  static const List<_OnboardingSlide> _slides = [
    _OnboardingSlide(
      title: 'Atur Tugas dengan Mudah',
      description:
          'Tidak ada lagi tugas yang terlewat. Semua terorganisir di satu tempat dengan rapi.',
      badge: 'Terorganisir',
      icon: Icons.assignment_turned_in_rounded,
      accentIconTop: Icons.check_circle_rounded,
      accentIconBottom: Icons.folder_copy_rounded,
      gradient: AppPalette.primaryGradient,
      glowColor: AppPalette.oceanBright,
    ),
    _OnboardingSlide(
      title: 'Pengingat Otomatis',
      description:
          'Dapatkan notifikasi sebelum tenggat waktu agar selalu tepat waktu mengumpulkan tugas.',
      badge: 'Tepat Waktu',
      icon: Icons.notifications_active_rounded,
      accentIconTop: Icons.alarm_on_rounded,
      accentIconBottom: Icons.schedule_rounded,
      gradient: AppPalette.cyanGradient,
      glowColor: AppPalette.cyan,
    ),
    _OnboardingSlide(
      title: 'Pantau Progres Belajar',
      description:
          'Lihat statistik dan riwayat tugas untuk terus meningkatkan produktivitasmu.',
      badge: 'Produktif',
      icon: Icons.bar_chart_rounded,
      accentIconTop: Icons.trending_up_rounded,
      accentIconBottom: Icons.emoji_events_rounded,
      gradient: AppPalette.emeraldGradient,
      glowColor: AppPalette.emerald,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _heroScale = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: Curves.easeOutBack,
      ),
    );
    _contentOpacity = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.1, 0.85, curve: Curves.easeOut),
    );
    _entranceController.forward();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finishOnboarding() async {
    await SessionHelper.setOnboardingSeen(true);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (_, _, _) => const LoginScreen(),
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.04),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppPalette.isDark;
    final isLastPage = _currentPage == _slides.length - 1;

    return Scaffold(
      body: AppPalette.buildAuroraBackground(
        child: SafeArea(
          child: ResponsiveContainer(
            maxWidth: 520,
            child: FadeTransition(
              opacity: _contentOpacity,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                gradient: AppPalette.primaryGradient,
                                boxShadow: AppPalette.glowShadow(
                                  AppPalette.oceanBright,
                                ),
                              ),
                              padding: const EdgeInsets.all(5),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: Image.asset(
                                  'assets/images/logo.png',
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'TugasKu',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppPalette.cardSurface,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: AppPalette.subtleBorder,
                            ),
                          ),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            child: Text(
                              '0${_currentPage + 1} / 0${_slides.length}',
                              key: ValueKey<int>(_currentPage),
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: isDark
                                    ? const Color(0xFF7DD3FC)
                                    : AppPalette.oceanBright,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      physics: const BouncingScrollPhysics(),
                      onPageChanged: (index) {
                        setState(() {
                          _currentPage = index;
                        });
                      },
                      itemCount: _slides.length,
                      itemBuilder: (context, index) {
                        return AnimatedBuilder(
                          animation: _pageController,
                          builder: (context, _) {
                            final double pageOffset =
                                (_pageController.hasClients &&
                                        _pageController.position.haveDimensions)
                                    ? (_pageController.page ??
                                            _currentPage.toDouble()) -
                                        index
                                    : (_currentPage - index).toDouble();
                            return _buildSlideContent(
                              context,
                              slide: _slides[index],
                              pageOffset: pageOffset,
                              isDark: isDark,
                            );
                          },
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(
                            _slides.length,
                            (index) => _buildDot(
                              index: index,
                              activeColor: _slides[_currentPage].glowColor,
                              isDark: isDark,
                            ),
                          ),
                        ),
                        const SizedBox(height: 28),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 260),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder: (child, animation) {
                            return FadeTransition(
                              opacity: animation,
                              child: ScaleTransition(
                                scale: Tween<double>(begin: 0.96, end: 1.0)
                                    .animate(animation),
                                child: child,
                              ),
                            );
                          },
                          child: isLastPage
                              ? PrimaryButton(
                                  key: const ValueKey<String>('start-btn'),
                                  text: 'MULAI SEKARANG',
                                  onPressed: _finishOnboarding,
                                )
                              : Row(
                                  key: const ValueKey<String>('nav-row'),
                                  children: [
                                    Expanded(
                                      child: TactileTap(
                                        onTap: () {
                                          _pageController.animateToPage(
                                            _slides.length - 1,
                                            duration: const Duration(
                                              milliseconds: 420,
                                            ),
                                            curve: Curves.easeOutCubic,
                                          );
                                        },
                                        child: Container(
                                          height: 52,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: AppPalette.cardSurface,
                                            borderRadius:
                                                BorderRadius.circular(16),
                                            border: Border.all(
                                              color: AppPalette.subtleBorder,
                                            ),
                                          ),
                                          child: Text(
                                            'LEWATI',
                                            style: GoogleFonts.inter(
                                              color: AppColors.textSecondary,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: 0.5,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      flex: 2,
                                      child: PrimaryButton(
                                        text: 'LANJUT',
                                        onPressed: () {
                                          _pageController.nextPage(
                                            duration: const Duration(
                                              milliseconds: 360,
                                            ),
                                            curve: Curves.easeOutCubic,
                                          );
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ],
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

  Widget _buildSlideContent(
    BuildContext context, {
    required _OnboardingSlide slide,
    required double pageOffset,
    required bool isDark,
  }) {
    final dist = pageOffset.abs().clamp(0.0, 1.0);
    final heroScale = 1.0 - (dist * 0.14);
    final heroOpacity = (1.0 - (dist * 0.35)).clamp(0.0, 1.0);
    final textOpacity = (1.0 - (dist * 0.65)).clamp(0.0, 1.0);

    return Center(
      child: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 28.0, vertical: 8.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ScaleTransition(
              scale: _heroScale,
              child: Opacity(
                opacity: heroOpacity,
                child: Transform.scale(
                  scale: heroScale,
                  child: SizedBox(
                    width: 184,
                    height: 184,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Outer halo ring (parallax layer 1)
                        Transform.translate(
                          offset: Offset(pageOffset * -14, 0),
                          child: Container(
                            width: 162,
                            height: 162,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: slide.glowColor.withValues(
                                alpha: isDark ? 0.14 : 0.08,
                              ),
                              border: Border.all(
                                color: slide.glowColor.withValues(
                                  alpha: isDark ? 0.25 : 0.15,
                                ),
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                        // Main Ocean Aurora squircle card
                        Transform.rotate(
                          angle: pageOffset * 0.05,
                          child: Container(
                            width: 112,
                            height: 112,
                            decoration: BoxDecoration(
                              gradient: slide.gradient,
                              borderRadius: BorderRadius.circular(32),
                              boxShadow: AppPalette.glowShadow(slide.glowColor),
                            ),
                            child: Icon(
                              slide.icon,
                              size: 56,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        // Floating accent chip top-right (parallax layer 2)
                        Positioned(
                          top: 14,
                          right: 12,
                          child: Transform.translate(
                            offset:
                                Offset(pageOffset * 26, -pageOffset.abs() * 8),
                            child: Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: AppPalette.cardSurface,
                                borderRadius: BorderRadius.circular(13),
                                border: Border.all(
                                  color: AppPalette.subtleBorder,
                                ),
                                boxShadow: AppPalette.cardShadow,
                              ),
                              child: Icon(
                                slide.accentIconTop,
                                size: 20,
                                color: slide.glowColor,
                              ),
                            ),
                          ),
                        ),
                        // Floating accent chip bottom-left (parallax layer 2)
                        Positioned(
                          bottom: 14,
                          left: 12,
                          child: Transform.translate(
                            offset:
                                Offset(pageOffset * 32, pageOffset.abs() * 8),
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: AppPalette.cardSurface,
                                borderRadius: BorderRadius.circular(13),
                                border: Border.all(
                                  color: AppPalette.subtleBorder,
                                ),
                                boxShadow: AppPalette.cardShadow,
                              ),
                              child: Icon(
                                slide.accentIconBottom,
                                size: 19,
                                color: slide.glowColor,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22),
            Opacity(
              opacity: textOpacity,
              child: Transform.translate(
                offset: Offset(pageOffset * 18, 0),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: slide.glowColor.withValues(
                          alpha: isDark ? 0.2 : 0.1,
                        ),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: slide.glowColor.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Text(
                        slide.badge.toUpperCase(),
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.1,
                          color: isDark
                              ? const Color(0xFF7DD3FC)
                              : slide.glowColor,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      slide.title,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      slide.description,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        color: AppColors.textSecondary,
                        height: 1.55,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDot({
    required int index,
    required Color activeColor,
    required bool isDark,
  }) {
    final isActive = _currentPage == index;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      height: 8,
      width: isActive ? 28 : 8,
      decoration: BoxDecoration(
        color: isActive
            ? activeColor
            : (isDark
                ? Colors.white.withValues(alpha: 0.22)
                : AppColors.primary.withValues(alpha: 0.2)),
        borderRadius: BorderRadius.circular(999),
      ),
    );
  }
}
