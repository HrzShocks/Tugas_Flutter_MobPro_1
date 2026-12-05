import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tugasku_flutter/helpers/session_helper.dart';
import 'package:tugasku_flutter/helpers/url_helper.dart';
import 'package:tugasku_flutter/models/pengumpulan_model.dart';
import 'package:tugasku_flutter/screens/subject_detail/widgets/subject_grade_recap_tab.dart';
import 'package:tugasku_flutter/utils/app_colors.dart';
import 'package:tugasku_flutter/utils/status_helpers.dart';

void main() {
  group('StatusHelpers', () {
    test('getDisplayStatus membedakan tampilan Guru dan Siswa', () {
      expect(
        StatusHelpers.getDisplayStatus('Guru', 'Belum Dikerjakan', null),
        'Berjalan',
      );
      expect(
        StatusHelpers.getDisplayStatus('Guru', 'Selesai', null),
        'Perlu Dinilai',
      );
      expect(
        StatusHelpers.getDisplayStatus('Guru', 'Selesai', '90'),
        'Selesai Dinilai',
      );
      expect(
        StatusHelpers.getDisplayStatus('Siswa', 'Belum Dikerjakan', null),
        'Belum Dikerjakan',
      );
    });

    test('getPriorityColor dan getStatusColor mengembalikan warna sesuai', () {
      expect(
        StatusHelpers.getPriorityColor('Tinggi'),
        AppColors.priorityTinggi,
      );
      expect(
        StatusHelpers.getPriorityColor('Sedang'),
        AppColors.prioritySedang,
      );
      expect(
        StatusHelpers.getPriorityColor('Rendah'),
        AppColors.priorityRendah,
      );
      expect(StatusHelpers.getStatusColor('Selesai'), AppColors.statusSelesai);
      expect(
        StatusHelpers.getStatusColor('Belum Dikerjakan'),
        AppColors.statusBelum,
      );
    });

    test('isLate mendeteksi tanggal lampau, masa depan, dan input tidak valid',
        () {
      expect(StatusHelpers.isLate('01 Januari 2020'), isTrue);
      expect(StatusHelpers.isLate('31 Desember 2099'), isFalse);
      expect(StatusHelpers.isLate('format-salah'), isFalse);
    });

    test('daysRemaining dan deadlineCountdownLabel menghitung countdown tepat',
        () {
      final ref = DateTime(2026, 12, 5, 10, 0);
      expect(
        StatusHelpers.daysRemaining('05 Desember 2026', now: ref),
        0,
      );
      expect(
        StatusHelpers.deadlineCountdownLabel('05 Desember 2026', now: ref),
        'Hari Ini!',
      );
      expect(
        StatusHelpers.deadlineCountdownLabel('06 Desember 2026', now: ref),
        'Besok',
      );
      expect(
        StatusHelpers.deadlineCountdownLabel('09 Desember 2026', now: ref),
        '4 hari lagi',
      );
      expect(
        StatusHelpers.deadlineCountdownLabel('03 Desember 2026', now: ref),
        'Terlambat 2 hari',
      );
      expect(
        StatusHelpers.deadlineCountdownLabel(
          '05 Desember 2026',
          isDone: true,
          now: ref,
        ),
        isNull,
      );
      expect(StatusHelpers.isDueSoon('07 Desember 2026', now: ref), isTrue);
      expect(StatusHelpers.isDueSoon('15 Desember 2026', now: ref), isFalse);
    });
  });

  group('SessionHelper', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('saveSession, baca sesi, dan clearSession bekerja dengan benar',
        () async {
      expect(await SessionHelper.getUid(), isNull);
      expect(await SessionHelper.hasSeenOnboarding(), isFalse);

      await SessionHelper.saveSession(
        uid: 'uid_001',
        role: 'Guru',
        namaLengkap: 'Pak Fuad',
        email: 'fuad@sekolah.id',
      );

      expect(await SessionHelper.getUid(), 'uid_001');
      expect(await SessionHelper.getRole(), 'guru');
      expect(await SessionHelper.getName(), 'Pak Fuad');
      expect(await SessionHelper.hasSeenOnboarding(), isTrue);

      await SessionHelper.clearSession();
      expect(await SessionHelper.getUid(), isNull);
      expect(await SessionHelper.getRole(), isNull);
      // Onboarding flag tetap true setelah logout agar langsung ke LoginScreen
      expect(await SessionHelper.hasSeenOnboarding(), isTrue);
    });

    test('setDarkMode dan isDarkMode menyimpan preferensi tema', () async {
      expect(await SessionHelper.isDarkMode(), isFalse);
      await SessionHelper.setDarkMode(true);
      expect(await SessionHelper.isDarkMode(), isTrue);
      await SessionHelper.setDarkMode(false);
      expect(await SessionHelper.isDarkMode(), isFalse);
    });
  });

  group('UrlHelper', () {
    test('parseSafeWebUri hanya mengizinkan http dan https valid', () {
      expect(
        UrlHelper.parseSafeWebUri('https://github.com/HrzShocks')?.host,
        'github.com',
      );
      expect(
        UrlHelper.parseSafeWebUri('http://example.com/tugas')?.scheme,
        'http',
      );
      expect(UrlHelper.parseSafeWebUri('javascript:alert(1)'), isNull);
      expect(UrlHelper.parseSafeWebUri('file:///etc/passwd'), isNull);
      expect(UrlHelper.parseSafeWebUri('bukan-url'), isNull);
      expect(UrlHelper.parseSafeWebUri(''), isNull);
    });
  });

  group('GradeRecapCalculator', () {
    test('averageScore dan formatAverage menghitung rata-rata nilai numerik',
        () {
      expect(
        GradeRecapCalculator.averageScore(['90', '80', '85', null, 'A']),
        closeTo(85.0, 0.001),
      );
      expect(GradeRecapCalculator.averageScore([null, '']), isNull);
      expect(GradeRecapCalculator.formatAverage(85.0), '85');
      expect(GradeRecapCalculator.formatAverage(85.5), '85.5');
      expect(GradeRecapCalculator.formatAverage(null), '-');
    });

    test('buildCsvReport menghasilkan format CSV rapi', () {
      final csv = GradeRecapCalculator.buildCsvReport(
        namaMapel: 'Mobile Programming 2',
        kelas: '19.5A',
        submissions: [
          PengumpulanModel(
            tugasId: 't1',
            mapelId: 'mp2',
            namaMapel: 'Mobile Programming 2',
            kelas: '19.5A',
            judulTugas: 'CRUD Flutter',
            guruId: 'g1',
            siswaId: 's1',
            namaSiswa: 'Haris Handoko',
            tautanTugas: 'https://github.com/HrzShocks',
            waktuKumpul: '05 Des 2026',
            nilai: '95',
          ),
        ],
      );
      expect(csv, contains('Rekap Nilai - Mobile Programming 2 (19.5A)'));
      expect(csv, contains('Haris Handoko,CRUD Flutter,Dinilai,95,05 Des 2026'));
    });
  });
}
