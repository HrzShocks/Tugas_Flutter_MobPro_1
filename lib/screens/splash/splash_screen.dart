import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../helpers/session_helper.dart';
import '../../services/auth_service.dart';
import '../../utils/app_colors.dart';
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
  late final Animation<double> _logoScale;
  late final Animation<double> _fadeIn;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );

    _logoScale = Tween<double>(begin: 0.86, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _fadeIn = CurvedAnimation(parent: _controller, curve: Curves.easeOut);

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
          return FadeTransition(opacity: fade, child: child);
        },
        transitionDuration: const Duration(milliseconds: 350),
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
      backgroundColor: AppPalette.canvasBg,
      body: SafeArea(
        child: Center(
          child: FadeTransition(
            opacity: _fadeIn,
            child: ScaleTransition(
              scale: _logoScale,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'assets/images/logo.png',
                    width: 96,
                    height: 96,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'TugasKu',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      color: AppColors.textPrimary,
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
}
