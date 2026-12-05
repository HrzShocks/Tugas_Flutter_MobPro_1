import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tugasku_flutter/main.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('TugasKu menampilkan SplashScreen lalu berpindah ke Onboarding',
      (WidgetTester tester) async {
    await tester.pumpWidget(const TugasKuApp());

    expect(find.text('TugasKu'), findsOneWidget);
    expect(find.text('Atur tugas rumahmu dengan mudah'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text('Atur Tugas dengan Mudah'), findsOneWidget);
  });
}
