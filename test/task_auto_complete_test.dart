import 'package:flutter_test/flutter_test.dart';
import 'package:tugasku_flutter/models/pengumpulan_model.dart';
import 'package:tugasku_flutter/services/task_service.dart';

PengumpulanModel _sub(String siswaId, {String? nilai}) {
  return PengumpulanModel(
    tugasId: 't1',
    mapelId: 'm1',
    siswaId: siswaId,
    namaSiswa: 'Siswa $siswaId',
    guruId: 'g1',
    judulTugas: 'Tugas 1',
    tautanTugas: 'https://example.com',
    waktuKumpul: '06 Desember 2026',
    nilai: nilai,
  );
}

void main() {
  group('TaskService.shouldAutoComplete', () {
    test('false jika kelas belum memiliki siswa', () {
      expect(
        TaskService.shouldAutoComplete(
          enrolledStudentIds: const [],
          submissions: const [],
        ),
        isFalse,
      );
    });

    test('false jika belum semua siswa mengumpulkan', () {
      expect(
        TaskService.shouldAutoComplete(
          enrolledStudentIds: const ['s1', 's2'],
          submissions: [_sub('s1', nilai: '90')],
        ),
        isFalse,
      );
    });

    test('false jika semua siswa sudah mengumpulkan tetapi belum semua dinilai', () {
      expect(
        TaskService.shouldAutoComplete(
          enrolledStudentIds: const ['s1', 's2'],
          submissions: [_sub('s1', nilai: '90'), _sub('s2', nilai: null)],
        ),
        isFalse,
      );
    });

    test('true jika seluruh siswa sudah mengumpulkan dan sudah dinilai', () {
      expect(
        TaskService.shouldAutoComplete(
          enrolledStudentIds: const ['s1', 's2'],
          submissions: [_sub('s1', nilai: '90'), _sub('s2', nilai: '85')],
        ),
        isTrue,
      );
    });
  });
}
