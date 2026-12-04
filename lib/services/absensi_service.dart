import 'package:cloud_firestore/cloud_firestore.dart';

class AbsensiService {
  final CollectionReference _absensiRef =
      FirebaseFirestore.instance.collection('absensi');

  // CREATE: Simpan data kehadiran baru
  Future<void> tambahAbsensi({
    required String nama,
    required String nim,
    required String status,
  }) async {
    await _absensiRef.add({
      'nama': nama,
      'nim': nim,
      'status': status, // 'Hadir', 'Izin', atau 'Sakit'
      'waktu': FieldValue.serverTimestamp(),
    });
  }

  // READ: Ambil daftar kehadiran secara real-time
  Stream<QuerySnapshot> getAbsensiStream() {
    return _absensiRef.orderBy('waktu', descending: true).snapshots();
  }

  // UPDATE: Ubah status kehadiran
  Future<void> updateStatus(String docId, String statusBaru) async {
    await _absensiRef.doc(docId).update({
      'status': statusBaru,
    });
  }

  // DELETE: Hapus data kehadiran
  Future<void> hapusAbsensi(String docId) async {
    await _absensiRef.doc(docId).delete();
  }
}