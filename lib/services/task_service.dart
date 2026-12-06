import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/task_model.dart';

class TaskService {
  final CollectionReference<Map<String, dynamic>> _tugasRef =
      FirebaseFirestore.instance.collection('tugas');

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
