import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/notification_model.dart';

class NotificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _notifRef =>
      _firestore.collection('notifikasi');

  /// READ: Pantau daftar notifikasi milik pengguna secara real-time (terbaru di atas).
  Stream<List<NotificationModel>> watchNotifications(String userId) {
    if (userId.isEmpty) return Stream.value(const []);
    return _notifRef
        .where('recipient_id', isEqualTo: userId)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((doc) => NotificationModel.fromFirestore(doc.data(), doc.id))
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  /// READ: Hitung jumlah notifikasi belum dibaca.
  Stream<int> watchUnreadCount(String userId) {
    return watchNotifications(userId)
        .map((items) => items.where((n) => !n.isRead).length);
  }

  /// CREATE: Kirim 1 notifikasi.
  Future<void> kirimNotifikasi(NotificationModel notif) async {
    if (notif.recipientId.isEmpty) return;
    await _notifRef.add(notif.toMap());
  }

  /// CREATE (Batch): Notifikasi tugas baru untuk semua siswa dalam kelas.
  Future<void> kirimNotifikasiTugasBaru({
    required List<String> siswaIds,
    required String guruId,
    required String namaGuru,
    required String judulTugas,
    required String namaMapel,
    required String taskId,
  }) async {
    final targets = siswaIds
        .where((uid) => uid.isNotEmpty && uid != guruId)
        .toSet()
        .toList();
    if (targets.isEmpty) return;

    const maxBatchSize = 450;
    for (var i = 0; i < targets.length; i += maxBatchSize) {
      final chunk = targets.sublist(
        i,
        i + maxBatchSize > targets.length ? targets.length : i + maxBatchSize,
      );
      final batch = _firestore.batch();
      for (final siswaId in chunk) {
        final notif = NotificationModel(
          recipientId: siswaId,
          senderId: guruId,
          title: 'Tugas Baru: $namaMapel',
          description: '$namaGuru menambahkan tugas "$judulTugas".',
          type: 'tugas_baru',
          relatedTaskId: taskId,
          createdAt: DateTime.now(),
        );
        batch.set(_notifRef.doc(), notif.toMap());
      }
      await batch.commit();
    }
  }

  /// CREATE: Notifikasi untuk guru saat siswa mengumpulkan tugas.
  Future<void> kirimNotifikasiPengumpulan({
    required String guruId,
    required String siswaId,
    required String namaSiswa,
    required String judulTugas,
    required String namaMapel,
    required String taskId,
  }) async {
    if (guruId.isEmpty || guruId == siswaId) return;
    await kirimNotifikasi(
      NotificationModel(
        recipientId: guruId,
        senderId: siswaId,
        title: 'Tugas Baru Terkumpul',
        description:
            '$namaSiswa mengumpulkan tugas "$judulTugas" pada mata pelajaran $namaMapel.',
        type: 'tugas_dikumpulkan',
        relatedTaskId: taskId,
        createdAt: DateTime.now(),
      ),
    );
  }

  /// CREATE: Notifikasi untuk siswa saat guru memberikan nilai.
  Future<void> kirimNotifikasiPenilaian({
    required String siswaId,
    required String guruId,
    required String judulTugas,
    required String nilai,
    required String taskId,
  }) async {
    if (siswaId.isEmpty || siswaId == guruId) return;
    await kirimNotifikasi(
      NotificationModel(
        recipientId: siswaId,
        senderId: guruId,
        title: 'Tugas Dinilai',
        description:
            'Tugas "$judulTugas" Anda telah dinilai. Anda mendapatkan nilai $nilai.',
        type: 'tugas_dinilai',
        relatedTaskId: taskId,
        createdAt: DateTime.now(),
      ),
    );
  }

  /// UPDATE: Tandai 1 notifikasi sebagai sudah dibaca.
  Future<void> tandaiDibaca(String notifId) async {
    await _notifRef.doc(notifId).update({'is_read': true});
  }

  /// UPDATE (Batch): Tandai semua notifikasi milik user sebagai sudah dibaca.
  Future<void> tandaiSemuaDibaca(String userId) async {
    if (userId.isEmpty) return;
    final snap = await _notifRef
        .where('recipient_id', isEqualTo: userId)
        .where('is_read', isEqualTo: false)
        .get();
    if (snap.docs.isEmpty) return;

    final batch = _firestore.batch();
    for (final doc in snap.docs) {
      batch.update(doc.reference, {'is_read': true});
    }
    await batch.commit();
  }

  /// DELETE: Hapus 1 notifikasi.
  Future<void> hapusNotifikasi(String notifId) async {
    await _notifRef.doc(notifId).delete();
  }
}
