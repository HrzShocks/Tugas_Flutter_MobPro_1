import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../helpers/session_helper.dart';
import '../../services/auth_service.dart';
import '../../utils/app_palette.dart';
import '../login/login_screen.dart';
import '../main/main_screen.dart';
import '../onboarding/onboarding_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  // Staggered compositor-only animations (transform & opacity untuk 60fps)
  late final Animation<double> _logoScale;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _ringScale;
  late final Animation<double> _ringOpacity;
  late final Animation<Offset> _titleSlide;
  late final Animation<double> _titleOpacity;
  late final Animation<Offset> _subtitleSlide;
  late final Animation<double> _subtitleOpacity;
  late final Animation<double> _progressFill;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1750),
    );

    _logoScale = Tween<double>(begin: 0.62, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.45, curve: Curves.easeOutBack),
      ),
    );
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.30, curve: Curves.easeOut),
      ),
    );

    // Efek gelombang halo memancar halus satu kali di belakang logo
    _ringScale = Tween<double>(begin: 0.85, end: 1.55).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.18, 0.78, curve: Curves.easeOutCubic),
      ),
    );
    _ringOpacity = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 0.38), weight: 30),
      TweenSequenceItem(tween: Tween(begin: 0.38, end: 0.0), weight: 70),
    ]).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.18, 0.78, curve: Curves.easeOut),
      ),
    );

    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.32),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.24, 0.62, curve: Curves.easeOutCubic),
      ),
    );
    _titleOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.24, 0.56, curve: Curves.easeOut),
      ),
    );

    _subtitleSlide = Tween<Offset>(
      begin: const Offset(0, 0.35),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.38, 0.74, curve: Curves.easeOutCubic),
      ),
    );
    _subtitleOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.38, 0.68, curve: Curves.easeOut),
      ),
    );

    _progressFill = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.15, 0.96, curve: Curves.easeInOutCubic),
      ),
    );

    _controller.forward();
    _resolveNextScreen();
  }

  Future<void> _resolveNextScreen() async {
    final results = await Future.wait([
      Future<void>.delayed(const Duration(seconds: 2)),
      _determineDestination(),
    ]);

    if (!mounted) return;
    final destination = results[1] as Widget;

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => destination,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final fade = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          final scale = Tween<double>(begin: 0.97, end: 1.0).animate(fade);
          return FadeTransition(
            opacity: fade,
            child: ScaleTransition(scale: scale, child: child),
          );
        },
        transitionDuration: const Duration(milliseconds: 450),
      ),
    );
  }

  Future<Widget> _determineDestination() async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null) {
        String? rawRole;
        try {
          final profile = await AuthService().getCurrentUserProfile();
          if (profile != null) {
            rawRole = profile.role;
            await SessionHelper.saveSession(
              uid: profile.uid,
              role: profile.role,
              namaLengkap: profile.namaLengkap,
              email: profile.email,
            );
          }
        } catch (_) {
          // Fallback ke sesi lokal saat offline
          rawRole = await SessionHelper.getRole();
        }

        if (rawRole != null && rawRole.isNotEmpty) {
          final formattedRole =
              rawRole.toLowerCase() == 'guru' ? 'Guru' : 'Siswa';
          return MainScreen(role: formattedRole);
        }

        // Profil tidak ditemukan di Firestore maupun lokal: paksa login ulang
        await AuthService().logout();
        return const LoginScreen();
      }
    } catch (_) {
      // Abaikan jika Firebase belum terinisialisasi (mis. pada widget test)
    }

    final seenOnboarding = await SessionHelper.hasSeenOnboarding();
    return seenOnboarding ? const LoginScreen() : const OnboardingScreen();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion && _controller.status != AnimationStatus.completed) {
      _controller.value = 1.0;
    }

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: AppPalette.primaryGradient,
        ),
        child: Stack(
          children: [
            // Ornamen pendar cahaya statis (compositor-friendly, 0 blur cost)
            Positioned(
              top: -90,
              right: -70,
              child: IgnorePointer(
                child: Container(
                  width: 280,
                  height: 280,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.10),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -110,
              left: -80,
              child: IgnorePointer(
                child: Container(
                  width: 300,
                  height: 300,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF67E8F9).withValues(alpha: 0.14),
                  ),
                ),
              ),
            ),

            // Konten Utama di Tengah
            SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Logo Squircle + Expanding Pulse Halo
                      SizedBox(
                        width: 170,
                        height: 170,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            AnimatedBuilder(
                              animation: _controller,
                              builder: (context, _) {
                                return Opacity(
                                  opacity: _ringOpacity.value,
                                  child: Transform.scale(
                                    scale: _ringScale.value,
                                    child: Container(
                                      width: 136,
                                      height: 136,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(38),
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 2.5,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                            ScaleTransition(
                              scale: _logoScale,
                              child: FadeTransition(
                                opacity: _logoOpacity,
                                child: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.20),
                                    borderRadius: BorderRadius.circular(36),
                                    border: Border.all(
                                      color: Colors.white.withValues(alpha: 0.42),
                                      width: 1.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFF041C33)
                                            .withValues(alpha: 0.28),
                                        blurRadius: 28,
                                        offset: const Offset(0, 14),
                                      ),
                                    ],
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(24),
                                    child: Image.asset(
                                      'assets/images/logo.png',
                                      width: 112,
                                      height: 112,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 26),

                      // Judul TugasKu (Slide + Fade)
                      SlideTransition(
                        position: _titleSlide,
                        child: FadeTransition(
                          opacity: _titleOpacity,
                          child: Text(
                            'TugasKu',
                            style: GoogleFonts.outfit(
                              fontSize: 42,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: -1,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Tagline (Staggered Slide + Fade)
                      SlideTransition(
                        position: _subtitleSlide,
                        child: FadeTransition(
                          opacity: _subtitleOpacity,
                          child: Text(
                            'Atur tugas rumahmu dengan mudah',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.inter(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w500,
                              color: Colors.white.withValues(alpha: 0.90),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 44),

                      // Sleek Progress Bar Tipis (GPU scaleX transform)
                      FadeTransition(
                        opacity: _subtitleOpacity,
                        child: Container(
                          width: 168,
                          height: 5,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.24),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: AnimatedBuilder(
                            animation: _progressFill,
                            builder: (context, child) {
                              return Transform.scale(
                                scaleX: _progressFill.value.clamp(0.05, 1.0),
                                alignment: Alignment.centerLeft,
                                child: child,
                              );
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: const Color(0xFFBAE6FD),
                                borderRadius: BorderRadius.circular(99),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
