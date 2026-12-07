import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../helpers/session_helper.dart';
import '../models/user_model.dart';
import '../utils/identity_number_validator.dart';
import '../utils/teacher_access_code_validator.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<String> _validateTeacherAccessCode(String? rawCode) async {
    final formatError = TeacherAccessCodeValidator.validateFormat(rawCode);
    if (formatError != null) {
      throw Exception(formatError);
    }

    final normalized = TeacherAccessCodeValidator.normalize(rawCode!);
    List<String> allowedCodes = const [
      TeacherAccessCodeValidator.defaultAccessCode,
    ];

    try {
      final configDoc =
          await _firestore.collection('app_config').doc('teacher_access').get();
      if (configDoc.exists) {
        final data = configDoc.data();
        final dynamic rawList = data?['codes'];
        if (rawList is List && rawList.isNotEmpty) {
          final parsed = rawList
              .map((item) => item.toString().trim())
              .where((item) => item.isNotEmpty)
              .toList();
          if (parsed.isNotEmpty) {
            allowedCodes = parsed;
          }
        } else {
          final dynamic single = data?['code'];
          if (single is String && single.trim().isNotEmpty) {
            allowedCodes = [single.trim()];
          }
        }
      }
    } catch (_) {
      // Abaikan jika gagal membaca sebelum login; Firestore Rules tetap memvalidasi saat create.
    }

    if (!TeacherAccessCodeValidator.isValidCode(
      normalized,
      allowedCodes: allowedCodes,
    )) {
      throw Exception(
        'Kode akses guru tidak valid. Hubungi admin atau pihak sekolah.',
      );
    }

    return normalized;
  }

  // 1. Daftar Akun Baru (dengan rollback jika penulisan profil Firestore gagal)
  Future<UserModel> registerWithEmail({
    required String namaLengkap,
    required String email,
    required String password,
    required String role,
    String? teacherAccessCode,
    String? nomorInduk,
  }) async {
    final normalizedRole = role.toLowerCase();
    final cleanedNomorInduk = IdentityNumberValidator.normalize(nomorInduk ?? '');
    if (cleanedNomorInduk.isNotEmpty) {
      final idError = IdentityNumberValidator.validateForRole(
        cleanedNomorInduk,
        role: normalizedRole,
      );
      if (idError != null) {
        throw Exception(idError);
      }
    }

    String? verifiedCode;
    if (normalizedRole == 'guru') {
      verifiedCode = await _validateTeacherAccessCode(teacherAccessCode);
    }

    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final userModel = UserModel(
      uid: credential.user!.uid,
      namaLengkap: namaLengkap.trim(),
      email: email.trim(),
      role: normalizedRole,
      nomorInduk: cleanedNomorInduk,
      createdAt: DateTime.now(),
    );

    final userMap = userModel.toMap();
    if (verifiedCode != null) {
      userMap['teacher_access_code'] = verifiedCode;
    }

    try {
      await _firestore
          .collection('users')
          .doc(userModel.uid)
          .set(userMap);
    } catch (_) {
      // Rollback akun Firebase Auth agar tidak menjadi orphan user
      try {
        await credential.user?.delete();
      } catch (_) {
        await _auth.signOut();
      }
      rethrow;
    }

    await SessionHelper.saveSession(
      uid: userModel.uid,
      role: userModel.role,
      namaLengkap: userModel.namaLengkap,
      email: userModel.email,
    );

    return userModel;
  }

  // 2. Login & Cek Kecocokan Role
  Future<UserModel> loginWithEmail({
    required String email,
    required String password,
    required String selectedRole,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final doc = await _firestore
        .collection('users')
        .doc(credential.user!.uid)
        .get();

    if (!doc.exists) {
      await _auth.signOut();
      throw Exception('Data pengguna tidak ditemukan.');
    }

    final userModel = UserModel.fromFirestore(doc.data()!, doc.id);

    if (userModel.role.toLowerCase() != selectedRole.toLowerCase()) {
      await _auth.signOut();
      throw Exception(
          'Akun ini terdaftar sebagai ${userModel.role.toUpperCase()}. Silakan pilih tab ${userModel.role}.');
    }

    await SessionHelper.saveSession(
      uid: userModel.uid,
      role: userModel.role,
      namaLengkap: userModel.namaLengkap,
      email: userModel.email,
    );

    return userModel;
  }

  // 3. Login / Daftar dengan Google (Support Web/Edge & Android)
  Future<UserModel> signInWithGoogle({
    required String selectedRole,
    String? teacherAccessCode,
    bool allowCreateGuru = false,
    String? nomorInduk,
  }) async {
    final normalizedRole = selectedRole.toLowerCase();
    final cleanedNomorInduk = IdentityNumberValidator.normalize(nomorInduk ?? '');
    if (cleanedNomorInduk.isNotEmpty) {
      final idError = IdentityNumberValidator.validateForRole(
        cleanedNomorInduk,
        role: normalizedRole,
        optional: true,
      );
      if (idError != null) {
        throw Exception(idError);
      }
    }

    final googleProvider = GoogleAuthProvider();

    final UserCredential userCredential = kIsWeb
        ? await _auth.signInWithPopup(googleProvider)
        : await _auth.signInWithProvider(googleProvider);

    final uid = userCredential.user!.uid;
    final docRef = _firestore.collection('users').doc(uid);
    final doc = await docRef.get();

    if (!doc.exists) {
      String? verifiedCode;
      if (normalizedRole == 'guru') {
        if (!allowCreateGuru) {
          await _auth.signOut();
          throw Exception(
            'Akun Google belum terdaftar sebagai Guru. Silakan daftar di halaman Daftar dengan Kode Akses Guru.',
          );
        }
        try {
          verifiedCode = await _validateTeacherAccessCode(teacherAccessCode);
        } catch (_) {
          await _auth.signOut();
          rethrow;
        }
      }

      final newUser = UserModel(
        uid: uid,
        namaLengkap: userCredential.user!.displayName ?? 'Pengguna TugasKu',
        email: userCredential.user!.email ?? '',
        role: normalizedRole,
        nomorInduk: cleanedNomorInduk,
        createdAt: DateTime.now(),
      );
      final userMap = newUser.toMap();
      if (verifiedCode != null) {
        userMap['teacher_access_code'] = verifiedCode;
      }
      await docRef.set(userMap);
      await SessionHelper.saveSession(
        uid: newUser.uid,
        role: newUser.role,
        namaLengkap: newUser.namaLengkap,
        email: newUser.email,
      );
      return newUser;
    }

    final existingUser = UserModel.fromFirestore(doc.data()!, doc.id);
    if (existingUser.role.toLowerCase() != selectedRole.toLowerCase()) {
      await _auth.signOut();
      throw Exception(
          'Akun Google ini terdaftar sebagai ${existingUser.role.toUpperCase()}.');
    }

    await SessionHelper.saveSession(
      uid: existingUser.uid,
      role: existingUser.role,
      namaLengkap: existingUser.namaLengkap,
      email: existingUser.email,
    );

    return existingUser;
  }

  // 4. Lupa Password
  Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  // 5. Ambil Profil User yang Sedang Login
  Future<UserModel?> getCurrentUserProfile() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    final doc = await _firestore.collection('users').doc(user.uid).get();
    if (!doc.exists) return null;
    return UserModel.fromFirestore(doc.data()!, doc.id);
  }

  // 5b. Pantau profil user secara real-time (untuk ProfileScreen)
  Stream<Map<String, dynamic>> watchUserProfileMap(String uid) {
    if (uid.isEmpty) return Stream.value(const {});
    return _firestore
        .collection('users')
        .doc(uid)
        .snapshots()
        .map((doc) => doc.data() ?? const <String, dynamic>{});
  }

  // 5c. Ambil data profil user tertentu berdasarkan UID (mis. daftar anggota kelas)
  Future<Map<String, dynamic>> getUserProfileMap(String uid) async {
    if (uid.isEmpty) return const {};
    final doc = await _firestore.collection('users').doc(uid).get();
    return doc.data() ?? const <String, dynamic>{};
  }

  // 5d. Perbarui profil user yang sedang login
  Future<void> updateUserProfile({
    required String uid,
    required String namaLengkap,
    required String nomorInduk,
    required String sekolah,
    required String jurusan,
  }) async {
    await _firestore.collection('users').doc(uid).set({
      'nama_lengkap': namaLengkap.trim(),
      'nomor_induk': nomorInduk.trim(),
      'sekolah': sekolah.trim(),
      'jurusan': jurusan.trim(),
    }, SetOptions(merge: true));
  }

  // 6. Logout & Bersihkan Sesi Lokal
  Future<void> logout() async {
    await SessionHelper.clearSession();
    await _auth.signOut();
  }
}