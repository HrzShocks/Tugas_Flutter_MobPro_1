import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // 1. Daftar Akun Baru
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
      role: role,
      createdAt: DateTime.now(),
    );

    await _firestore
        .collection('users')
        .doc(userModel.uid)
        .set(userModel.toMap());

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

    if (userModel.role != selectedRole) {
      await _auth.signOut();
      throw Exception(
          'Akun ini terdaftar sebagai ${userModel.role.toUpperCase()}. Silakan pilih tab ${userModel.role}.');
    }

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
        role: selectedRole,
        createdAt: DateTime.now(),
      );
      await docRef.set(newUser.toMap());
      return newUser;
    }

    final existingUser = UserModel.fromFirestore(doc.data()!, doc.id);
    if (existingUser.role != selectedRole) {
      await _auth.signOut();
      throw Exception(
          'Akun Google ini terdaftar sebagai ${existingUser.role.toUpperCase()}.');
    }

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

  // 6. Logout
  Future<void> logout() async {
    await _auth.signOut();
  }
}