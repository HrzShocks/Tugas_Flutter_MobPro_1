import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../helpers/session_helper.dart';
import '../models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // 1. Daftar Akun Baru (dengan rollback jika penulisan profil Firestore gagal)
  Future<UserModel> registerWithEmail({
    required String namaLengkap,
    required String email,
    required String password,
    required String role,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final userModel = UserModel(
      uid: credential.user!.uid,
      namaLengkap: namaLengkap.trim(),
      email: email.trim(),
      role: role.toLowerCase(),
      createdAt: DateTime.now(),
    );

    try {
      await _firestore
          .collection('users')
          .doc(userModel.uid)
          .set(userModel.toMap());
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
  Future<UserModel> signInWithGoogle({required String selectedRole}) async {
    final googleProvider = GoogleAuthProvider();

    final UserCredential userCredential = kIsWeb
        ? await _auth.signInWithPopup(googleProvider)
        : await _auth.signInWithProvider(googleProvider);

    final uid = userCredential.user!.uid;
    final docRef = _firestore.collection('users').doc(uid);
    final doc = await docRef.get();

    if (!doc.exists) {
      final newUser = UserModel(
        uid: uid,
        namaLengkap: userCredential.user!.displayName ?? 'Pengguna TugasKu',
        email: userCredential.user!.email ?? '',
        role: selectedRole.toLowerCase(),
        createdAt: DateTime.now(),
      );
      await docRef.set(newUser.toMap());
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