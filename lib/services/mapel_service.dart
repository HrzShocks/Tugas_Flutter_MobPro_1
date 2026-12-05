import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/mapel_model.dart';

class MapelService {
  final CollectionReference _mapelRef =
      FirebaseFirestore.instance.collection('mata_pelajaran');

  // Guru: Tambah Mata Pelajaran / Kelas Baru
  Future<void> tambahMataPelajaran(MapelModel mapel) async {
    final kode = mapel.kodeMapel.trim().toLowerCase();
    final doc = await _mapelRef.doc(kode).get();

    if (doc.exists) {
      throw Exception('Kode Mata Pelajaran "$kode" sudah digunakan.');
    }

    await _mapelRef.doc(kode).set(mapel.toMap());
  }

  // Guru: Ambil daftar mata pelajaran milik guru secara real-time
  Stream<List<MapelModel>> getMapelGuru(String guruId) {
    return _mapelRef
        .where('guru_id', isEqualTo: guruId)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => MapelModel.fromFirestore(
                doc.data() as Map<String, dynamic>, doc.id))
            .toList());
  }

  // Siswa: Gabung kelas memakai kode mapel
  Future<MapelModel> gabungKelas({
    required String kodeKelas,
    required String siswaId,
  }) async {
    final kode = kodeKelas.trim().toLowerCase();
    final docRef = _mapelRef.doc(kode);
    final doc = await docRef.get();

    if (!doc.exists) {
      throw Exception('Kode kelas "$kode" tidak ditemukan.');
    }

    await docRef.update({
      'siswa_ids': FieldValue.arrayUnion([siswaId]),
    });

    return MapelModel.fromFirestore(doc.data() as Map<String, dynamic>, doc.id);
  }

  // Pantau satu mata pelajaran secara real-time berdasarkan kode
  Stream<MapelModel?> watchMapelById(String kodeMapel) {
    final normalized = kodeMapel.trim().toLowerCase();
    if (normalized.isEmpty) return Stream.value(null);
    return _mapelRef.doc(normalized).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      return MapelModel.fromFirestore(
        doc.data() as Map<String, dynamic>,
        doc.id,
      );
    });
  }

  // Guru: Perbarui data mata pelajaran yang sudah ada
  Future<void> updateMataPelajaran({
    required String kodeMapel,
    required String namaMapel,
    required String kelas,
    required String jurusan,
  }) async {
    final kode = kodeMapel.trim().toLowerCase();
    await _mapelRef.doc(kode).update({
      'nama_mapel': namaMapel.trim(),
      'kelas': kelas.trim(),
      'jurusan': jurusan.trim(),
    });
  }

  // Guru: Hapus mata pelajaran berdasarkan kode mapel
  Future<void> hapusMataPelajaran(String kodeMapel) async {
    final kode = kodeMapel.trim().toLowerCase();
    await _mapelRef.doc(kode).delete();
  }

  // Siswa: Keluar dari kelas berdasarkan kode mapel
  Future<void> keluarKelas({
    required String kodeKelas,
    required String siswaId,
  }) async {
    final kode = kodeKelas.trim().toLowerCase();
    await _mapelRef.doc(kode).update({
      'siswa_ids': FieldValue.arrayRemove([siswaId]),
    });
  }

  // Siswa: Ambil daftar mata pelajaran yang diikuti siswa
  Stream<List<MapelModel>> getMapelSiswa(String siswaId) {
    return _mapelRef
        .where('siswa_ids', arrayContains: siswaId)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => MapelModel.fromFirestore(
                doc.data() as Map<String, dynamic>, doc.id))
            .toList());
  }
}