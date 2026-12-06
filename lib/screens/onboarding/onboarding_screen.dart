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
  final String sectionLabel;
  final Color accentColor;

  const _OnboardingSlide({
    required this.title,
    required this.description,
    required this.sectionLabel,
    required this.accentColor,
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
  late final Animation<double> _cardScale;
  late final Animation<double> _contentOpacity;
  int _currentPage = 0;

  static const List<_OnboardingSlide> _slides = [
    _OnboardingSlide(
      title: 'Atur Tugas dengan Mudah',
      description:
          'Tidak ada lagi tugas yang terlewat. Semua terorganisir di satu tempat dengan rapi.',
      sectionLabel: 'DAFTAR TUGAS',
      accentColor: AppPalette.royalBlue,
    ),
    _OnboardingSlide(
      title: 'Pengingat Otomatis',
      description:
          'Dapatkan notifikasi sebelum tenggat waktu agar selalu tepat waktu mengumpulkan tugas.',
      sectionLabel: 'PENGINGAT TENGGAT',
      accentColor: AppPalette.amber,
    ),
    _OnboardingSlide(
      title: 'Pantau Progres Belajar',
      description:
          'Lihat statistik dan riwayat tugas untuk terus meningkatkan produktivitasmu.',
      sectionLabel: 'REKAP NILAI & PROGRES',
      accentColor: AppPalette.emerald,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _cardScale = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: Curves.easeOutCubic,
      ),
    );
    _contentOpacity = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.05, 0.9, curve: Curves.easeOut),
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
        transitionDuration: const Duration(milliseconds: 360),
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
                begin: const Offset(0, 0.03),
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
    final isLastPage = _currentPage == _slides.length - 1;

    return Scaffold(
      backgroundColor: AppPalette.canvasBg,
      body: SafeArea(
        child: ResponsiveContainer(
          maxWidth: 520,
          child: FadeTransition(
            opacity: _contentOpacity,
            child: Column(
              children: [
                // Header: 3 garis progress bar tipis (tanpa logo, tanpa capsule)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
                  child: Row(
                    children: List.generate(_slides.length, (index) {
                      final isActiveOrPassed = index <= _currentPage;
                      return Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 240),
                          curve: Curves.easeOutCubic,
                          height: 4,
                          margin: EdgeInsets.only(
                            right: index == _slides.length - 1 ? 0 : 8,
                          ),
                          decoration: BoxDecoration(
                            color: isActiveOrPassed
                                ? AppPalette.royalBlue
                                : AppPalette.subtleBorder,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    physics: const ClampingScrollPhysics(),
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
                          final double pageOffset = (_pageController.hasClients &&
                                  _pageController.position.haveDimensions)
                              ? (_pageController.page ??
                                      _currentPage.toDouble()) -
                                  index
                              : (_currentPage - index).toDouble();
                          return _buildSlideContent(
                            context,
                            index: index,
                            slide: _slides[index],
                            pageOffset: pageOffset,
                          );
                        },
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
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
                                      duration:
                                          const Duration(milliseconds: 360),
                                      curve: Curves.easeOutCubic,
                                    );
                                  },
                                  child: Container(
                                    height: 54,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: AppPalette.cardSurface,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: AppPalette.subtleBorder,
                                      ),
                                    ),
                                    child: Text(
                                      'LEWATI',
                                      style: GoogleFonts.outfit(
                                        fontSize: 15,
                                        color: AppColors.textSecondary,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 1.0,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: PrimaryButton(
                                  text: 'LANJUT',
                                  onPressed: () {
                                    _pageController.nextPage(
                                      duration:
                                          const Duration(milliseconds: 320),
                                      curve: Curves.easeOutCubic,
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSlideContent(
    BuildContext context, {
    required int index,
    required _OnboardingSlide slide,
    required double pageOffset,
  }) {
    final dist = pageOffset.abs().clamp(0.0, 1.0);
    final cardScale = 1.0 - (dist * 0.06);
    final cardOpacity = (1.0 - (dist * 0.35)).clamp(0.0, 1.0);
    final textOpacity = (1.0 - (dist * 0.65)).clamp(0.0, 1.0);

    return Center(
      child: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScaleTransition(
              scale: _cardScale,
              child: Opacity(
                opacity: cardOpacity,
                child: Transform.scale(
                  scale: cardScale,
                  child: Transform.translate(
                    offset: Offset(pageOffset * -18, 0),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppPalette.cardSurface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppPalette.subtleBorder),
                        boxShadow: AppPalette.cardShadow,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                slide.sectionLabel,
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.9,
                                  color: slide.accentColor,
                                ),
                              ),
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: slide.accentColor,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _buildPreviewBody(index, pageOffset),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 28),
            Opacity(
              opacity: textOpacity,
              child: Transform.translate(
                offset: Offset(pageOffset * 14, 0),
                child: Column(
                  children: [
                    Text(
                      slide.title,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      slide.description,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 14.5,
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

  Widget _buildPreviewBody(int index, double pageOffset) {
    switch (index) {
      case 0:
        return Column(
          children: [
            _buildTaskPreviewRow(
              title: 'Laporan Praktikum Web',
              meta: 'Pemrograman Web • Hari Ini',
              status: 'Selesai',
              statusColor: AppPalette.emerald,
              isChecked: true,
            ),
            const SizedBox(height: 10),
            Transform.translate(
              offset: Offset(pageOffset * 8, 0),
              child: _buildTaskPreviewRow(
                title: 'Latihan Basis Data',
                meta: 'Basis Data • Besok',
                status: 'Berjalan',
                statusColor: AppPalette.royalBlue,
                isChecked: false,
              ),
            ),
          ],
        );
      case 1:
        return Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppPalette.cardSurfaceAlt,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppPalette.subtleBorder),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppPalette.amber.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.notifications_active_rounded,
                      size: 19,
                      color: AppPalette.amber,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Quiz Mobile Programming II',
                          style: GoogleFonts.inter(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Tenggat berakhir hari ini pukul 23:59',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Transform.translate(
              offset: Offset(pageOffset * 8, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Status Pengingat',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppPalette.rose.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'Hari Ini!',
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppPalette.rose,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      default:
        const bars = [
          ('T1', 0.72, '78'),
          ('T2', 0.84, '86'),
          ('T3', 0.96, '95'),
          ('T4', 0.90, '90'),
        ];
        return Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Rata-rata Nilai',
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  '87.3 / 100',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppPalette.emerald,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 76,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: bars.map((bar) {
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            bar.$3,
                            style: GoogleFonts.inter(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            height: 44 * bar.$2,
                            decoration: BoxDecoration(
                              color: bar.$1 == 'T3'
                                  ? AppPalette.emerald
                                  : AppPalette.royalBlue,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            bar.$1,
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        );
    }
  }

  Widget _buildTaskPreviewRow({
    required String title,
    required String meta,
    required String status,
    required Color statusColor,
    required bool isChecked,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppPalette.cardSurfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppPalette.subtleBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: isChecked ? statusColor : AppPalette.cardSurface,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: isChecked ? statusColor : AppPalette.subtleBorder,
                width: 1.5,
              ),
            ),
            child: isChecked
                ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
                : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              status,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: statusColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
