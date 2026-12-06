import 'package:flutter_test/flutter_test.dart';
import 'package:tugasku_flutter/utils/status_helpers.dart';

void main() {
  final now = DateTime(2026, 12, 6, 12, 0);

  group('StatusHelpers Guru vs Siswa overdue labels', () {
    test('Guru menampilkan Berjalan sebelum atau tepat hari tenggat', () {
      expect(
        StatusHelpers.getDisplayStatus(
          'Guru',
          'Belum Dikerjakan',
          null,
          deadline: '06 Desember 2026',
          now: now,
        ),
        'Berjalan',
      );
    });

    test('Guru menampilkan Lewat Tenggat dan Berakhir X hari lalu saat lewat', () {
      expect(
        StatusHelpers.getDisplayStatus(
          'Guru',
          'Belum Dikerjakan',
          null,
          deadline: '05 Desember 2026',
          now: now,
        ),
        'Lewat Tenggat',
      );
      expect(
        StatusHelpers.deadlineCountdownLabel(
          '05 Desember 2026',
          role: 'Guru',
          now: now,
        ),
        'Berakhir 1 hari lalu',
      );
    });

    test('Siswa tetap menampilkan Belum Dikerjakan dan Terlambat X hari', () {
      expect(
        StatusHelpers.getDisplayStatus(
          'Siswa',
          'Belum Dikerjakan',
          null,
          deadline: '05 Desember 2026',
          now: now,
        ),
        'Belum Dikerjakan',
      );
      expect(
        StatusHelpers.deadlineCountdownLabel(
          '05 Desember 2026',
          role: 'Siswa',
          now: now,
        ),
        'Terlambat 1 hari',
      );
    });
  });
}
