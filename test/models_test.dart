import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tugasku_flutter/models/mapel_model.dart';
import 'package:tugasku_flutter/models/notification_model.dart';
import 'package:tugasku_flutter/models/pengumpulan_model.dart';
import 'package:tugasku_flutter/models/task_model.dart';

void main() {
  group('MapelModel', () {
    test('fromFirestore membaca skema kanonis snake_case dengan benar', () {
      final mapel = MapelModel.fromFirestore({
        'kode_mapel': '  MTK01 ',
        'nama_mapel': 'Matematika',
        'kelas': 'XI MIPA 1',
        'jurusan': 'MIPA',
        'guru_id': 'guru_123',
        'nama_guru': 'Pak Fuad',
        'siswa_ids': ['s1', 's2'],
      }, 'doc_fallback');

      expect(mapel.kodeMapel, 'mtk01');
      expect(mapel.namaMapel, 'Matematika');
      expect(mapel.kelas, 'XI MIPA 1');
      expect(mapel.jurusan, 'MIPA');
      expect(mapel.guruId, 'guru_123');
      expect(mapel.namaGuru, 'Pak Fuad');
      expect(mapel.siswaIds, ['s1', 's2']);
    });

    test('fromFirestore kompatibel dengan key legacy bahasa Inggris', () {
      final mapel = MapelModel.fromFirestore({
        'name': 'Fisika',
        'className': 'X MIPA 2',
        'major': 'MIPA',
        'teacherId': 'g_old',
        'teacher': 'Bu Sari',
        'studentIds': ['s9'],
      }, 'fis02');

      expect(mapel.kodeMapel, 'fis02');
      expect(mapel.namaMapel, 'Fisika');
      expect(mapel.kelas, 'X MIPA 2');
      expect(mapel.guruId, 'g_old');
      expect(mapel.namaGuru, 'Bu Sari');
      expect(mapel.siswaIds, ['s9']);
    });

    test('toMap menormalisasi kode_mapel menjadi huruf kecil tanpa spasi', () {
      const mapel = MapelModel(
        kodeMapel: '  BIO_10  ',
        namaMapel: ' Biologi ',
        kelas: ' X MIPA 1 ',
        jurusan: ' MIPA ',
        guruId: 'g1',
        namaGuru: ' Bu Rina ',
      );

      final map = mapel.toMap();
      expect(map['kode_mapel'], 'bio_10');
      expect(map['nama_mapel'], 'Biologi');
      expect(map['kelas'], 'X MIPA 1');
      expect(map['jurusan'], 'MIPA');
      expect(map['nama_guru'], 'Bu Rina');
    });

    test('copyWith memperbarui field tertentu tanpa mengubah lainnya', () {
      const original = MapelModel(
        kodeMapel: 'mtk1',
        namaMapel: 'Matematika',
        kelas: 'X 1',
        jurusan: 'MIPA',
        guruId: 'g1',
        namaGuru: 'Pak Budi',
      );
      final updated = original.copyWith(namaMapel: 'Matematika Lanjut');

      expect(updated.kodeMapel, 'mtk1');
      expect(updated.namaMapel, 'Matematika Lanjut');
      expect(updated.kelas, 'X 1');
    });
  });

  group('TaskModel', () {
    test('formatIndonesianDate dan parseIndonesianDate konsisten', () {
      final date = DateTime(2026, 6, 5);
      final formatted = TaskModel.formatIndonesianDate(date);
      expect(formatted, '05 Juni 2026');

      final parsed = TaskModel.parseIndonesianDate(formatted);
      expect(parsed, isNotNull);
      expect(parsed!.year, 2026);
      expect(parsed.month, 6);
      expect(parsed.day, 5);
      expect(parsed.hour, 23);
    });

    test('fromFirestore membaca skema kanonis maupun legacy + Timestamp', () {
      final deadlineTs = Timestamp.fromDate(DateTime(2026, 12, 20));
      final task = TaskModel.fromFirestore({
        'subjectCode': 'MTK01',
        'teacherId': 'g1',
        'title': 'Tugas Aljabar',
        'subject': 'Matematika',
        'className': 'X MIPA 1',
        'teacher': 'Pak Fuad',
        'description': 'Kerjakan halaman 10',
        'givenDate': '01 Desember 2026',
        'deadline': deadlineTs,
        'priority': 'Tinggi',
      }, 'task_01');

      expect(task.id, 'task_01');
      expect(task.subjectCode, 'mtk01');
      expect(task.teacherId, 'g1');
      expect(task.title, 'Tugas Aljabar');
      expect(task.deadline, '20 Desember 2026');
      expect(task.priority, 'Tinggi');
    });

    test('toMap hanya menulis skema kanonis snake_case + deadline_at', () {
      final task = TaskModel(
        subjectCode: 'MTK01',
        teacherId: 'g1',
        title: 'Ujian Bab 1',
        subject: 'Matematika',
        className: 'X MIPA 1',
        teacher: 'Pak Fuad',
        description: 'Kumpulkan dalam bentuk PDF',
        givenDate: '01 Desember 2026',
        deadline: '15 Desember 2026',
        status: 'Belum Dikerjakan',
        priority: 'Tinggi',
      );

      final map = task.toMap();
      expect(map['mapel_id'], 'mtk01');
      expect(map['guru_id'], 'g1');
      expect(map['judul'], 'Ujian Bab 1');
      expect(map['tenggat_waktu'], '15 Desember 2026');
      expect(map['deadline_at'], isA<Timestamp>());
      expect(map.containsKey('title'), isFalse);
      expect(map.containsKey('subjectCode'), isFalse);
    });
  });

  group('PengumpulanModel', () {
    test('fromFirestore mendeteksi isGraded untuk nilai int maupun String', () {
      final ungraded = PengumpulanModel.fromFirestore({
        'tugas_id': 't1',
        'mapel_id': 'mtk01',
        'siswa_id': 's1',
        'nama_siswa': 'Haris',
        'tautan_tugas': 'https://github.com/haris/demo',
        'waktu_kumpul': '04 Desember 2026, 20:00 WIB',
      }, 't1_s1');

      expect(ungraded.isGraded, isFalse);
      expect(ungraded.status, 'Dikumpulkan');

      final graded = PengumpulanModel.fromFirestore({
        'tugas_id': 't1',
        'mapel_id': 'mtk01',
        'siswa_id': 's1',
        'nama_siswa': 'Haris',
        'tautan_tugas': 'https://github.com/haris/demo',
        'nilai': 95,
        'catatan_guru': 'Bagus sekali!',
      }, 't1_s1');

      expect(graded.isGraded, isTrue);
      expect(graded.nilai, '95');
      expect(graded.status, 'Dinilai');
      expect(graded.catatanGuru, 'Bagus sekali!');
    });
  });

  group('NotificationModel', () {
    test('relativeTime menghasilkan format Bahasa Indonesia yang tepat', () {
      final now = DateTime.now();

      final justNow = NotificationModel(
        recipientId: 'u1',
        senderId: 'u2',
        title: 'Tes',
        description: 'Desc',
        type: 'tugas_baru',
        createdAt: now.subtract(const Duration(seconds: 20)),
      );
      expect(justNow.relativeTime, 'Baru saja');

      final tenMinAgo = NotificationModel(
        recipientId: 'u1',
        senderId: 'u2',
        title: 'Tes',
        description: 'Desc',
        type: 'tugas_baru',
        createdAt: now.subtract(const Duration(minutes: 10)),
      );
      expect(tenMinAgo.relativeTime, '10 menit yang lalu');

      final threeHoursAgo = NotificationModel(
        recipientId: 'u1',
        senderId: 'u2',
        title: 'Tes',
        description: 'Desc',
        type: 'tugas_dinilai',
        createdAt: now.subtract(const Duration(hours: 3)),
      );
      expect(threeHoursAgo.relativeTime, '3 jam yang lalu');
    });
  });
}
