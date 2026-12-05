import 'package:flutter_test/flutter_test.dart';
import 'package:tugasku_flutter/screens/task_detail/widgets/task_submissions_sheet.dart';

void main() {
  group('GradeValidator', () {
    test('menolak input kosong atau spasi saja', () {
      expect(GradeValidator.validate(null), 'Nilai tidak boleh kosong');
      expect(GradeValidator.validate(''), 'Nilai tidak boleh kosong');
      expect(GradeValidator.validate('   '), 'Nilai tidak boleh kosong');
    });

    test('menolak input bukan angka', () {
      expect(
        GradeValidator.validate('abc'),
        'Masukkan angka yang valid (0 - 100)',
      );
      expect(
        GradeValidator.validate('95.5.2'),
        'Masukkan angka yang valid (0 - 100)',
      );
    });

    test('menolak nilai di luar rentang 0 - 100', () {
      expect(
        GradeValidator.validate('-1'),
        'Nilai harus antara 0 sampai 100',
      );
      expect(
        GradeValidator.validate('101'),
        'Nilai harus antara 0 sampai 100',
      );
      expect(
        GradeValidator.validate('100.5'),
        'Nilai harus antara 0 sampai 100',
      );
    });

    test('menerima nilai valid 0 - 100 termasuk koma desimal', () {
      expect(GradeValidator.validate('0'), isNull);
      expect(GradeValidator.validate('100'), isNull);
      expect(GradeValidator.validate('87.5'), isNull);
      expect(GradeValidator.validate('87,5'), isNull);
    });

    test('normalize merapikan format bilangan bulat dan desimal', () {
      expect(GradeValidator.normalize(' 90.0 '), '90');
      expect(GradeValidator.normalize('85,50'), '85.5');
      expect(GradeValidator.normalize('88,25'), '88.25');
    });
  });
}
