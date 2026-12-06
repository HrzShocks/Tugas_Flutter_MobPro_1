import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tugasku_flutter/screens/register/register_screen.dart';
import 'package:tugasku_flutter/utils/teacher_access_code_validator.dart';

void main() {
  group('TeacherAccessCodeValidator', () {
    test('menolak kode kosong atau kurang dari 6 karakter', () {
      expect(
        TeacherAccessCodeValidator.validateFormat(null),
        'Kode akses guru wajib diisi',
      );
      expect(
        TeacherAccessCodeValidator.validateFormat('   '),
        'Kode akses guru wajib diisi',
      );
      expect(
        TeacherAccessCodeValidator.validateFormat('12345'),
        'Kode akses guru minimal 6 karakter',
      );
    });

    test('menerima format kode yang valid (>= 6 karakter)', () {
      expect(
        TeacherAccessCodeValidator.validateFormat(
          TeacherAccessCodeValidator.defaultAccessCode,
        ),
        isNull,
      );
      expect(TeacherAccessCodeValidator.validateFormat('  guru2026  '), isNull);
    });

    test('normalize merapikan spasi dan huruf kapital', () {
      expect(
        TeacherAccessCodeValidator.normalize('  guru-tugasku-2026 '),
        'GURU-TUGASKU-2026',
      );
    });

    test('isValidCode memvalidasi kode default maupun daftar kode kustom', () {
      expect(
        TeacherAccessCodeValidator.isValidCode('guru-tugasku-2026'),
        isTrue,
      );
      expect(TeacherAccessCodeValidator.isValidCode('SALAH-123'), isFalse);
      expect(
        TeacherAccessCodeValidator.isValidCode(
          'smpn1-guru',
          allowedCodes: const ['SMPN1-GURU', 'ADMIN-2026'],
        ),
        isTrue,
      );
      expect(
        TeacherAccessCodeValidator.isValidCode(
          TeacherAccessCodeValidator.defaultAccessCode,
          allowedCodes: const ['SMPN1-GURU'],
        ),
        isFalse,
      );
    });
  });

  group('RegisterScreen Kode Akses Guru', () {
    testWidgets(
      'field Kode Akses Guru hanya muncul ketika role Guru dipilih',
      (tester) async {
        await tester.pumpWidget(const MaterialApp(home: RegisterScreen()));
        await tester.pump();

        expect(find.text('Kode Akses Guru'), findsNothing);

        final guruSegment = find.text('Guru');
        await tester.ensureVisible(guruSegment);
        await tester.tap(guruSegment);
        await tester.pumpAndSettle();

        expect(find.text('Kode Akses Guru'), findsOneWidget);
        expect(
          find.text(
            'Khusus pendaftaran Guru. Minta kode akses ke pihak sekolah atau admin.',
          ),
          findsOneWidget,
        );

        final siswaSegment = find.text('Siswa');
        await tester.ensureVisible(siswaSegment);
        await tester.tap(siswaSegment);
        await tester.pumpAndSettle();

        expect(find.text('Kode Akses Guru'), findsNothing);
      },
    );
  });
}
