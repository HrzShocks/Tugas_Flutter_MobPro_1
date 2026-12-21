import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/pengumpulan_model.dart';

class SubmissionService {
  final CollectionReference<Map<String, dynamic>> _subRef =
      FirebaseFirestore.instance.collection('pengumpulan_tugas');

  /// ID dokumen deterministik agar 1 siswa hanya punya 1 submission per tugas.
  String buildDocId(String taskId, String siswaId) => '${taskId}_$siswaId';

  /// Siswa: Pantau status pengumpulan milik siswa pada 1 tugas.
  Stream<PengumpulanModel?> watchSubmissionForStudent(
    String taskId,
    String siswaId,
  ) {
    if (taskId.isEmpty || siswaId.isEmpty) return Stream.value(null);
    return _subRef.doc(buildDocId(taskId, siswaId)).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      return PengumpulanModel.fromFirestore(doc.data()!, doc.id);
    });
  }

  /// Siswa: Ambil seluruh pengumpulan milik siswa secara real-time.
  Stream<List<PengumpulanModel>> watchSubmissionsByStudent(String siswaId) {
    if (siswaId.isEmpty) return Stream.value(const []);
    return _subRef
        .where('siswa_id', isEqualTo: siswaId)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => PengumpulanModel.fromFirestore(doc.data(), doc.id))
            .toList());
  }

  /// Guru: Ambil seluruh pengumpulan siswa pada kelas milik guru secara real-time.
  Stream<List<PengumpulanModel>> watchSubmissionsByGuru(String guruId) {
    if (guruId.isEmpty) return Stream.value(const []);
    return _subRef
        .where('guru_id', isEqualTo: guruId)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => PengumpulanModel.fromFirestore(doc.data(), doc.id))
            .toList());
  }

  /// Guru: Ambil daftar siswa yang sudah mengumpulkan 1 tugas tertentu.
  /// Menyertakan filter `guru_id` agar lolos Firestore Security Rules.
  Stream<List<PengumpulanModel>> watchSubmissionsByTask(
    String taskId, {
    String? guruId,
  }) {
    if (taskId.isEmpty) return Stream.value(const []);
    Query<Map<String, dynamic>> query =
        _subRef.where('tugas_id', isEqualTo: taskId);
    final normalizedGuruId = guruId?.trim() ?? '';
    if (normalizedGuruId.isNotEmpty) {
      query = query.where('guru_id', isEqualTo: normalizedGuruId);
    }
    return query.snapshots().map((snap) => snap.docs
        .map((doc) => PengumpulanModel.fromFirestore(doc.data(), doc.id))
        .toList());
  }

  /// Guru: Ambil seluruh pengumpulan pada satu mata pelajaran tertentu.
  /// Menyertakan filter `guru_id` agar lolos Firestore Security Rules.
  Stream<List<PengumpulanModel>> watchSubmissionsByMapel(
    String kodeMapel, {
    String? guruId,
  }) {
    final normalized = kodeMapel.trim().toLowerCase();
    if (normalized.isEmpty) return Stream.value(const []);
    Query<Map<String, dynamic>> query =
        _subRef.where('mapel_id', isEqualTo: normalized);
    final normalizedGuruId = guruId?.trim() ?? '';
    if (normalizedGuruId.isNotEmpty) {
      query = query.where('guru_id', isEqualTo: normalizedGuruId);
    }
    return query.snapshots().map((snap) => snap.docs
        .map((doc) => PengumpulanModel.fromFirestore(doc.data(), doc.id))
        .toList());
  }

  /// CREATE / UPDATE: Siswa mengumpulkan atau memperbarui tautan tugas.
  Future<void> kumpulkanTugas(PengumpulanModel submission) async {
    final docId = submission.id ??
        buildDocId(submission.tugasId, submission.siswaId);
    await _subRef.doc(docId).set(
          submission.toMap(),
          SetOptions(merge: true),
        );
  }

  /// UPDATE: Guru memberikan nilai dan feedback pada pengumpulan siswa.
  Future<void> beriNilai({
    required String submissionId,
    required String nilai,
    required String catatanGuru,
  }) async {
    await _subRef.doc(submissionId).update({
      'nilai': nilai.trim(),
      'catatan_guru': catatanGuru.trim(),
      'status': 'Dinilai',
      'graded_at': FieldValue.serverTimestamp(),
    });
  }

  /// DELETE: Siswa membatalkan pengumpulan tugas (selama belum dinilai guru).
  Future<void> batalkanPengumpulan(String submissionId) async {
    await _subRef.doc(submissionId).delete();
  }
}
