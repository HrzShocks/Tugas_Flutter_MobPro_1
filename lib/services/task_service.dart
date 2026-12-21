import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/pengumpulan_model.dart';
import '../models/task_model.dart';

class TaskService {
  final CollectionReference<Map<String, dynamic>> _tugasRef =
      FirebaseFirestore.instance.collection('tugas');

  /// Mengembalikan `true` jika kelas memiliki siswa dan seluruh siswa sudah
  /// mengumpulkan serta seluruh pengumpulan sudah diberi nilai oleh guru.
  static bool shouldAutoComplete({
    required List<String> enrolledStudentIds,
    required List<PengumpulanModel> submissions,
  }) {
    final activeIds =
        enrolledStudentIds.where((id) => id.trim().isNotEmpty).toSet();
    if (activeIds.isEmpty) return false;

    final gradedStudentIds = submissions
        .where((s) => s.siswaId.trim().isNotEmpty && s.isGraded)
        .map((s) => s.siswaId.trim())
        .toSet();

    return activeIds.every(gradedStudentIds.contains);
  }

  /// Guru: Ambil seluruh tugas milik guru secara real-time.
  Stream<List<TaskModel>> watchTasksByGuru(String guruId) {
    if (guruId.isEmpty) return Stream.value(const []);
    return _tugasRef
        .where('guru_id', isEqualTo: guruId)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => TaskModel.fromFirestore(doc.data(), doc.id))
            .toList());
  }

  /// Ambil seluruh tugas pada satu mata pelajaran tertentu secara real-time.
  Stream<List<TaskModel>> watchTasksByMapel(String kodeMapel) {
    final normalized = kodeMapel.trim().toLowerCase();
    if (normalized.isEmpty) return Stream.value(const []);
    return _tugasRef
        .where('mapel_id', isEqualTo: normalized)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => TaskModel.fromFirestore(doc.data(), doc.id))
            .toList());
  }

  /// Siswa: Ambil tugas hanya dari daftar mata pelajaran yang diikuti (limit 30 whereIn).
  Stream<List<TaskModel>> watchTasksByMapelIds(List<String> kodeMapelList) {
    final normalized = kodeMapelList
        .map((k) => k.trim().toLowerCase())
        .where((k) => k.isNotEmpty)
        .toSet()
        .take(30)
        .toList();

    if (normalized.isEmpty) return Stream.value(const []);

    return _tugasRef
        .where('mapel_id', whereIn: normalized)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => TaskModel.fromFirestore(doc.data(), doc.id))
            .toList());
  }

  /// Ambil satu tugas berdasarkan ID dokumen.
  Future<TaskModel?> getTaskById(String taskId) async {
    if (taskId.isEmpty) return null;
    final doc = await _tugasRef.doc(taskId).get();
    if (!doc.exists || doc.data() == null) return null;
    return TaskModel.fromFirestore(doc.data()!, doc.id);
  }

  /// CREATE: Guru menambahkan tugas baru, mengembalikan document ID.
  Future<String> tambahTugas(TaskModel task) async {
    final docRef = await _tugasRef.add(task.toMap());
    return docRef.id;
  }

  /// UPDATE: Guru memperbarui data tugas yang sudah ada.
  Future<void> updateTugas({
    required String taskId,
    required String kodeMapel,
    required String namaMapel,
    required String kelas,
    required String judul,
    required String deskripsi,
    required String deadline,
    required String prioritas,
  }) async {
    final deadlineAt = TaskModel.parseIndonesianDate(deadline);
    await _tugasRef.doc(taskId).update({
      'mapel_id': kodeMapel.trim().toLowerCase(),
      'nama_mapel': namaMapel.trim(),
      'kelas': kelas.trim(),
      'judul': judul.trim(),
      'deskripsi': deskripsi.trim(),
      'tenggat_waktu': deadline.trim(),
      if (deadlineAt != null) 'deadline_at': Timestamp.fromDate(deadlineAt),
      'prioritas': prioritas,
    });
  }

  /// UPDATE: Guru menandai tugas selesai atau membukanya kembali.
  Future<void> updateStatusTugas({
    required String taskId,
    required String status,
  }) async {
    await _tugasRef.doc(taskId).update({'status': status});
  }

  /// Cek apakah seluruh siswa kelas sudah mengumpulkan & dinilai; jika ya,
  /// otomatis ubah status tugas menjadi `Selesai`.
  Future<bool> checkAndAutoCompleteTask(String taskId) async {
    if (taskId.isEmpty) return false;
    final tugasSnap = await _tugasRef.doc(taskId).get();
    if (!tugasSnap.exists) return false;
    final tugasData = tugasSnap.data();
    if (tugasData == null || tugasData['status'] == 'Selesai') return false;

    final mapelId = (tugasData['mapel_id'] ?? '').toString().trim();
    if (mapelId.isEmpty) return false;

    final mapelSnap = await FirebaseFirestore.instance
        .collection('mata_pelajaran')
        .doc(mapelId)
        .get();
    if (!mapelSnap.exists) return false;
    final rawIds = mapelSnap.data()?['siswa_ids'];
    final enrolledIds = rawIds is List
        ? rawIds.map((e) => e.toString()).toList()
        : const <String>[];

    final guruId = (tugasData['guru_id'] ?? '').toString().trim();
    Query<Map<String, dynamic>> subsQuery = FirebaseFirestore.instance
        .collection('pengumpulan_tugas')
        .where('tugas_id', isEqualTo: taskId);
    if (guruId.isNotEmpty) {
      subsQuery = subsQuery.where('guru_id', isEqualTo: guruId);
    }
    final subsSnap = await subsQuery.get();
    final submissions = subsSnap.docs
        .map((doc) => PengumpulanModel.fromFirestore(doc.data(), doc.id))
        .toList();

    if (!shouldAutoComplete(
      enrolledStudentIds: enrolledIds,
      submissions: submissions,
    )) {
      return false;
    }

    await updateStatusTugas(taskId: taskId, status: 'Selesai');
    return true;
  }

  /// DELETE: Guru menghapus tugas berdasarkan ID dokumen.
  Future<void> hapusTugas(String taskId) async {
    await _tugasRef.doc(taskId).delete();
  }

  /// Ambil pesan diskusi tugas secara real-time.
  Stream<QuerySnapshot<Map<String, dynamic>>> watchDiscussion(String taskId) {
    if (taskId.isEmpty) return const Stream.empty();
    return _tugasRef
        .doc(taskId)
        .collection('diskusi')
        .orderBy('created_at', descending: false)
        .snapshots();
  }

  /// Kirim pesan baru ke ruang diskusi tugas.
  Future<void> kirimPesanDiskusi({
    required String taskId,
    required String senderId,
    required String senderName,
    required String senderRole,
    required String message,
    required String time,
  }) async {
    await _tugasRef.doc(taskId).collection('diskusi').add({
      'sender_id': senderId,
      'sender_name': senderName,
      'sender_role': senderRole,
      'message': message.trim(),
      'time': time,
      'created_at': FieldValue.serverTimestamp(),
    });
  }
}
