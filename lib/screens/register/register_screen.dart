import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/auth_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_palette.dart';
import '../../utils/identity_number_validator.dart';
import '../../utils/teacher_access_code_validator.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/neo_card.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/responsive_container.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  String _selectedRole = 'Siswa';
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _identityNumberController = TextEditingController();
  final _teacherCodeController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _identityNumberController.dispose();
    _teacherCodeController.dispose();
    super.dispose();
  }

  String _getFirebaseErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'Email sudah terdaftar. Silakan gunakan email lain atau masuk.';
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'weak-password':
        return 'Password terlalu lemah (minimal 6 karakter).';
      case 'operation-not-allowed':
      case 'configuration-not-found':
        return 'Metode Email/Password belum diaktifkan di Firebase Console.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Silakan tunggu beberapa saat.';
      case 'network-request-failed':
        return 'Koneksi internet bermasalah. Periksa jaringan Anda.';
      default:
        return 'Auth Error (${e.code}): ${e.message ?? 'Terjadi kesalahan saat mendaftar.'}';
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.inter(fontWeight: FontWeight.w500),
        ),
        backgroundColor: AppColors.statusBelum,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  Future<void> _handleRegister() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      await AuthService().registerWithEmail(
        namaLengkap: _nameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        role: _selectedRole.toLowerCase(), // 'siswa' atau 'guru'
        teacherAccessCode:
            _selectedRole == 'Guru' ? _teacherCodeController.text : null,
        nomorInduk: IdentityNumberValidator.normalize(
          _identityNumberController.text,
        ),
      );

      // Logout sesi sementara agar user login bersih dari halaman Masuk
      await AuthService().logout();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Registrasi berhasil sebagai $_selectedRole! Silakan masuk.',
            style: GoogleFonts.inter(fontWeight: FontWeight.w500),
          ),
          backgroundColor: AppColors.statusSelesai,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      _showErrorSnackBar(_getFirebaseErrorMessage(e));
    } on FirebaseException catch (e) {
      if (!mounted) return;
      _showErrorSnackBar(
        'Database Error (${e.code}): ${e.message ?? 'Gagal menyimpan data profil ke Firestore.'}',
      );
    } catch (e) {
      if (!mounted) return;
      _showErrorSnackBar(
        'Gagal mendaftar: ${e.toString().replaceAll('Exception: ', '')}',
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleGoogleRegister() async {
    if (_isLoading) return;

    final idError = IdentityNumberValidator.validateForRole(
      _identityNumberController.text,
      role: _selectedRole,
      optional: true,
    );
    if (idError != null) {
      _showErrorSnackBar(idError);
      return;
    }

    if (_selectedRole == 'Guru') {
      final codeError = TeacherAccessCodeValidator.validateFormat(
        _teacherCodeController.text,
      );
      if (codeError != null) {
        _showErrorSnackBar(codeError);
        return;
      }
    }

    setState(() => _isLoading = true);

    try {
      final cleanedNomorInduk = IdentityNumberValidator.normalize(
        _identityNumberController.text,
      );
      await AuthService().signInWithGoogle(
        selectedRole: _selectedRole.toLowerCase(), // 'siswa' atau 'guru'
        teacherAccessCode:
            _selectedRole == 'Guru' ? _teacherCodeController.text : null,
        allowCreateGuru: _selectedRole == 'Guru',
        nomorInduk: cleanedNomorInduk.isNotEmpty ? cleanedNomorInduk : null,
      );

      await AuthService().logout();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Akun Google berhasil didaftarkan sebagai $_selectedRole! Silakan masuk.',
            style: GoogleFonts.inter(fontWeight: FontWeight.w500),
          ),
          backgroundColor: AppColors.statusSelesai,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      _showErrorSnackBar(
        'Google Auth (${e.code}): ${e.message ?? 'Gagal daftar dengan Google.'}',
      );
    } on FirebaseException catch (e) {
      if (!mounted) return;
      _showErrorSnackBar(
        'Database Error (${e.code}): ${e.message ?? 'Gagal menyimpan profil Google.'}',
      );
    } catch (e) {
      if (!mounted) return;
      _showErrorSnackBar(e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppPalette.buildAuroraBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: ResponsiveContainer(
                maxWidth: 460,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        tooltip: 'Kembali',
                        icon: const Icon(Icons.arrow_back),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Daftar Akun',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Silakan lengkapi data Anda',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Register Form Card
                    NeoCard(
                      padding: const EdgeInsets.all(24),
                      borderRadius: 24,
                      child: Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            CustomTextField(
                              controller: _nameController,
                              label: 'Nama Lengkap',
                              hint: 'Masukkan nama Anda',
                              icon: Icons.person_outline,
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Nama tidak boleh kosong';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            CustomTextField(
                              controller: _emailController,
                              label: 'Email',
                              hint: 'Masukkan email Anda',
                              icon: Icons.email_outlined,
                              keyboardType: TextInputType.emailAddress,
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Email tidak boleh kosong';
                                }
                                final emailRegex =
                                    RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
                                if (!emailRegex.hasMatch(value)) {
                                  return 'Format email tidak valid';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            CustomTextField(
                              controller: _passwordController,
                              label: 'Password',
                              hint: '••••••••',
                              icon: Icons.lock_outline,
                              isPassword: _obscurePassword,
                              suffixIcon: IconButton(
                                tooltip: _obscurePassword
                                    ? 'Tampilkan password'
                                    : 'Sembunyikan password',
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  color: AppColors.textSecondary,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _obscurePassword = !_obscurePassword;
                                  });
                                },
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Password tidak boleh kosong';
                                }
                                if (value.length < 6) {
                                  return 'Password minimal 6 karakter';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            CustomTextField(
                              controller: _confirmPasswordController,
                              label: 'Konfirmasi Password',
                              hint: '••••••••',
                              icon: Icons.lock_outline,
                              isPassword: _obscureConfirmPassword,
                              suffixIcon: IconButton(
                                tooltip: _obscureConfirmPassword
                                    ? 'Tampilkan konfirmasi password'
                                    : 'Sembunyikan konfirmasi password',
                                icon: Icon(
                                  _obscureConfirmPassword
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  color: AppColors.textSecondary,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _obscureConfirmPassword =
                                        !_obscureConfirmPassword;
                                  });
                                },
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Konfirmasi password tidak boleh kosong';
                                }
                                if (value != _passwordController.text) {
                                  return 'Password tidak cocok';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 24),

                            // M3 Segmented Control for Role
                            SizedBox(
                              width: double.infinity,
                              child: SegmentedButton<String>(
                                segments: const [
                                  ButtonSegment<String>(
                                    value: 'Siswa',
                                    label: Text('Siswa'),
                                    icon: Icon(Icons.school_outlined),
                                  ),
                                  ButtonSegment<String>(
                                    value: 'Guru',
                                    label: Text('Guru'),
                                    icon: Icon(Icons.badge_outlined),
                                  ),
                                ],
                                selected: {_selectedRole},
                                onSelectionChanged: _isLoading
                                    ? null
                                    : (selection) {
                                        final role = selection.first;
                                        if (_selectedRole != role) {
                                          HapticFeedback.selectionClick();
                                          setState(() {
                                            _selectedRole = role;
                                            _identityNumberController.clear();
                                            if (role != 'Guru') {
                                              _teacherCodeController.clear();
                                            }
                                          });
                                        }
                                      },
                              ),
                            ),

                            const SizedBox(height: 16),
                            CustomTextField(
                              controller: _identityNumberController,
                              label:
                                  _selectedRole == 'Siswa' ? 'NISN' : 'NIP / NUPTK',
                              hint: _selectedRole == 'Siswa'
                                  ? 'Contoh: 0081234567 (10 digit)'
                                  : 'Masukkan 8–18 digit angka',
                              icon: Icons.badge_outlined,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(
                                  _selectedRole == 'Siswa' ? 10 : 18,
                                ),
                              ],
                              validator: (value) =>
                                  IdentityNumberValidator.validateForRole(
                                value,
                                role: _selectedRole,
                              ),
                            ),

                            AnimatedSize(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutCubic,
                              child: _selectedRole == 'Guru'
                                  ? Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        const SizedBox(height: 16),
                                        CustomTextField(
                                          controller: _teacherCodeController,
                                          label: 'Kode Akses Guru',
                                          hint: 'Masukkan kode akses dari sekolah',
                                          icon: Icons.vpn_key_outlined,
                                          validator: (value) {
                                            if (_selectedRole != 'Guru') {
                                              return null;
                                            }
                                            return TeacherAccessCodeValidator
                                                .validateFormat(value);
                                          },
                                        ),
                                        const SizedBox(height: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 10,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .surfaceContainerHighest,
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons.verified_user_outlined,
                                                size: 18,
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .primary,
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Text(
                                                  'Khusus pendaftaran Guru. Minta kode akses ke pihak sekolah atau admin.',
                                                  style: GoogleFonts.inter(
                                                    fontSize: 12,
                                                    color: Theme.of(context)
                                                        .colorScheme
                                                        .onSurfaceVariant,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    )
                                  : const SizedBox.shrink(),
                            ),

                            const SizedBox(height: 28),
                            PrimaryButton(
                              text: 'DAFTAR',
                              icon: Icons.person_add_outlined,
                              isLoading: _isLoading,
                              loadingText: 'MENDAFTAR...',
                              onPressed: _handleRegister,
                            ),
                            const SizedBox(height: 22),
                            Row(
                              children: [
                                Expanded(
                                    child: Divider(color: AppColors.border)),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16),
                                  child: Text(
                                    'Atau daftar dengan',
                                    style: GoogleFonts.inter(
                                      color: AppColors.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                Expanded(
                                    child: Divider(color: AppColors.border)),
                              ],
                            ),
                            const SizedBox(height: 20),
                            SizedBox(
                              width: double.infinity,
                              height: 52,
                              child: OutlinedButton(
                                onPressed:
                                    _isLoading ? null : _handleGoogleRegister,
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerLow,
                                  side: BorderSide(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .outlineVariant,
                                  ),
                                  shape: const StadiumBorder(),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Image.asset(
                                      'assets/images/google_logo.png',
                                      height: 20,
                                      width: 20,
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      'Daftar dengan Google',
                                      style: GoogleFonts.inter(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 15,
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
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}