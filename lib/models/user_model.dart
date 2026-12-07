import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String namaLengkap;
  final String email;
  final String role; // 'siswa' atau 'guru'
  final String nomorInduk;
  final DateTime createdAt;

  UserModel({
    required this.uid,
    required this.namaLengkap,
    required this.email,
    required this.role,
    this.nomorInduk = '',
    required this.createdAt,
  });

  factory UserModel.fromFirestore(Map<String, dynamic> data, String id) {
    return UserModel(
      uid: id,
      namaLengkap: data['nama_lengkap'] ?? '',
      email: data['email'] ?? '',
      role: data['role'] ?? 'siswa',
      nomorInduk: (data['nomor_induk'] ?? '').toString().trim(),
      createdAt: (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    final trimmedNomorInduk = nomorInduk.trim();
    return {
      'nama_lengkap': namaLengkap,
      'email': email,
      'role': role,
      if (trimmedNomorInduk.isNotEmpty) 'nomor_induk': trimmedNomorInduk,
      'created_at': Timestamp.fromDate(createdAt),
    };
  }
}