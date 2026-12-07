import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tugasku_flutter/models/user_model.dart';
import 'package:tugasku_flutter/screens/register/register_screen.dart';
import 'package:tugasku_flutter/utils/identity_number_validator.dart';

void main() {
  group('IdentityNumberValidator', () {
    test('mewajibkan NISN tepat 10 digit angka untuk Siswa', () {
      expect(
        IdentityNumberValidator.validateForRole('', role: 'Siswa'),
        'NISN wajib diisi',
      );
      expect(
        IdentityNumberValidator.validateForRole('123456789', role: 'Siswa'),
        'NISN harus terdiri dari tepat 10 digit angka',
      );
      expect(
        IdentityNumberValidator.validateForRole('12345678901', role: 'Siswa'),
        'NISN harus terdiri dari tepat 10 digit angka',
      );
      expect(
        IdentityNumberValidator.validateForRole('008123456A', role: 'Siswa'),
        'NISN hanya boleh berisi angka',
      );
      expect(
        IdentityNumberValidator.validateForRole('0081234567', role: 'Siswa'),
        isNull,
      );
    });

    test('menerima NIP / NUPTK 8-18 digit angka untuk Guru', () {
      expect(
        IdentityNumberValidator.validateForRole('', role: 'Guru'),
        'NIP / NUPTK wajib diisi',
      );
      expect(
        IdentityNumberValidator.validateForRole('1234567', role: 'Guru'),
        'NIP / NUPTK harus 8 sampai 18 digit angka',
      );
      expect(
        IdentityNumberValidator.validateForRole(
          '1234567890123456789',
          role: 'Guru',
        ),
        'NIP / NUPTK harus 8 sampai 18 digit angka',
      );
      expect(
        IdentityNumberValidator.validateForRole('12345678', role: 'Guru'),
        isNull,
      );
      expect(
        IdentityNumberValidator.validateForRole(
          '198501012010011001',
          role: 'Guru',
        ),
        isNull,
      );
    });

    test('mode optional membolehkan kosong tetapi tetap cek jika diisi', () {
      expect(
        IdentityNumberValidator.validateForRole(
          '   ',
          role: 'Siswa',
          optional: true,
        ),
        isNull,
      );
      expect(
        IdentityNumberValidator.validateForRole(
          '12345',
          role: 'Siswa',
          optional: true,
        ),
        'NISN harus terdiri dari tepat 10 digit angka',
      );
    });

    test('normalize menghapus spasi di antara atau tepi angka', () {
      expect(
        IdentityNumberValidator.normalize(' 0081 2345 67 '),
        '0081234567',
      );
    });
  });

  group('UserModel nomorInduk', () {
    test('menyimpan dan membaca nomor_induk saat tersedia', () {
      final user = UserModel(
        uid: 'u1',
        namaLengkap: 'Siswa Satu',
        email: 'siswa@example.com',
        role: 'siswa',
        nomorInduk: '0081234567',
        createdAt: DateTime(2026),
      );

      final map = user.toMap();
      expect(map['nomor_induk'], '0081234567');

      final parsed = UserModel.fromFirestore(map, 'u1');
      expect(parsed.nomorInduk, '0081234567');
    });
  });

  group('RegisterScreen field identitas dinamis', () {
    testWidgets(
      'menampilkan NISN untuk Siswa dan berganti ke NIP / NUPTK untuk Guru',
      (tester) async {
        await tester.pumpWidget(const MaterialApp(home: RegisterScreen()));
        await tester.pump();

        expect(find.text('NISN'), findsOneWidget);
        expect(find.text('NIP / NUPTK'), findsNothing);
        expect(find.text('Kode Akses Guru'), findsNothing);

        final guruSegment = find.text('Guru');
        await tester.ensureVisible(guruSegment);
        await tester.tap(guruSegment);
        await tester.pumpAndSettle();

        expect(find.text('NISN'), findsNothing);
        expect(find.text('NIP / NUPTK'), findsOneWidget);
        expect(find.text('Kode Akses Guru'), findsOneWidget);

        final siswaSegment = find.text('Siswa');
        await tester.ensureVisible(siswaSegment);
        await tester.tap(siswaSegment);
        await tester.pumpAndSettle();

        expect(find.text('NISN'), findsOneWidget);
        expect(find.text('NIP / NUPTK'), findsNothing);
        expect(find.text('Kode Akses Guru'), findsNothing);
      },
    );
  });
}
