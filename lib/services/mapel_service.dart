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