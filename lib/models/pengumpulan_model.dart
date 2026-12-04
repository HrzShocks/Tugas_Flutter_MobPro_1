import 'package:cloud_firestore/cloud_firestore.dart';
import 'task_model.dart';

class PengumpulanModel {
  final String? id;
  final String tugasId;
  final String judulTugas;
  final String mapelId;
  final String namaMapel;
  final String kelas;
  final String guruId;
  final String siswaId;
  final String namaSiswa;
  final String emailSiswa;
  final String tautanTugas;
  final String catatanSiswa;
  final String waktuKumpul;
  final String status; // 'Dikumpulkan' atau 'Dinilai'
  final String? nilai;
  final String? catatanGuru;
  final DateTime? submittedAt;
  final DateTime? gradedAt;

  const PengumpulanModel({
    this.id,
    required this.tugasId,
    this.judulTugas = '',
    required this.mapelId,
    this.namaMapel = '',
    this.kelas = '',
    this.guruId = '',
    required this.siswaId,
    required this.namaSiswa,
    this.emailSiswa = '',
    required this.tautanTugas,
    this.catatanSiswa = '',
    required this.waktuKumpul,
    this.status = 'Dikumpulkan',
    this.nilai,
    this.catatanGuru,
    this.submittedAt,
    this.gradedAt,
  });

  bool get isGraded => nilai != null && nilai!.trim().isNotEmpty;

  static DateTime? _toDateTime(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  static String _parseWaktuKumpul(dynamic value, DateTime? submittedAt) {
    if (value is String && value.trim().isNotEmpty) return value;
    if (value is Timestamp) {
      return TaskModel.formatIndonesianDate(value.toDate());
    }
    if (submittedAt != null) {
      return TaskModel.formatIndonesianDate(submittedAt);
    }
    return '';
  }

  factory PengumpulanModel.fromFirestore(
    Map<String, dynamic> data,
    String id,
  ) {
    final submittedAt = _toDateTime(data['submitted_at']) ??
        _toDateTime(data['waktu_kumpul']);
    final gradedAt = _toDateTime(data['graded_at']);
    final rawNilai = data['nilai']?.toString().trim();

    return PengumpulanModel(
      id: id,
      tugasId: (data['tugas_id'] ?? '').toString(),
      judulTugas: (data['judul_tugas'] ?? '').toString(),
      mapelId: (data['mapel_id'] ?? '').toString().trim().toLowerCase(),
      namaMapel: (data['nama_mapel'] ?? '').toString(),
      kelas: (data['kelas'] ?? '').toString(),
      guruId: (data['guru_id'] ?? '').toString(),
      siswaId: (data['siswa_id'] ?? '').toString(),
      namaSiswa: (data['nama_siswa'] ?? 'Siswa').toString(),
      emailSiswa: (data['email_siswa'] ?? '').toString(),
      tautanTugas: (data['tautan_tugas'] ?? '').toString(),
      catatanSiswa: (data['catatan_siswa'] ?? '').toString(),
      waktuKumpul: _parseWaktuKumpul(data['waktu_kumpul'], submittedAt),
      status: (data['status'] ??
              ((rawNilai != null && rawNilai.isNotEmpty)
                  ? 'Dinilai'
                  : 'Dikumpulkan'))
          .toString(),
      nilai: (rawNilai != null && rawNilai.isNotEmpty) ? rawNilai : null,
      catatanGuru: (data['catatan_guru'] ?? data['feedback'])?.toString(),
      submittedAt: submittedAt,
      gradedAt: gradedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'tugas_id': tugasId,
      'judul_tugas': judulTugas,
      'mapel_id': mapelId.trim().toLowerCase(),
      'nama_mapel': namaMapel,
      'kelas': kelas,
      'guru_id': guruId,
      'siswa_id': siswaId,
      'nama_siswa': namaSiswa,
      'email_siswa': emailSiswa,
      'tautan_tugas': tautanTugas.trim(),
      'catatan_siswa': catatanSiswa.trim(),
      'waktu_kumpul': waktuKumpul,
      'status': status,
      if (nilai != null) 'nilai': nilai,
      if (catatanGuru != null) 'catatan_guru': catatanGuru,
      'submitted_at': submittedAt != null
          ? Timestamp.fromDate(submittedAt!)
          : FieldValue.serverTimestamp(),
      if (gradedAt != null) 'graded_at': Timestamp.fromDate(gradedAt!),
    };
  }
}
