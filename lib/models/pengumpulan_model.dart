import 'package:cloud_firestore/cloud_firestore.dart';

class PengumpulanModel {
  final String? id;
  final String tugasId;
  final String mapelId;
  final String siswaId;
  final String namaSiswa;
  final String tautanTugas;
  final String status; // 'Perlu Dinilai' atau 'Dinilai'
  final int? nilai;
  final DateTime waktuKumpul;

  PengumpulanModel({
    this.id,
    required this.tugasId,
    required this.mapelId,
    required this.siswaId,
    required this.namaSiswa,
    required this.tautanTugas,
    this.status = 'Perlu Dinilai',
    this.nilai,
    required this.waktuKumpul,
  });

  factory PengumpulanModel.fromFirestore(Map<String, dynamic> data, String id) {
    return PengumpulanModel(
      id: id,
      tugasId: data['tugas_id'] ?? '',
      mapelId: data['mapel_id'] ?? '',
      siswaId: data['siswa_id'] ?? '',
      namaSiswa: data['nama_siswa'] ?? '',
      tautanTugas: data['tautan_tugas'] ?? '',
      status: data['status'] ?? 'Perlu Dinilai',
      nilai: data['nilai'],
      waktuKumpul:
          (data['waktu_kumpul'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'tugas_id': tugasId,
      'mapel_id': mapelId,
      'siswa_id': siswaId,
      'nama_siswa': namaSiswa,
      'tautan_tugas': tautanTugas.trim(),
      'status': status,
      'nilai': nilai,
      'waktu_kumpul': Timestamp.fromDate(waktuKumpul),
    };
  }
}