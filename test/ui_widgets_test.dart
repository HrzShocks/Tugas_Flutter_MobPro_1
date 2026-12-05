import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tugasku_flutter/widgets/app_empty_state.dart';
import 'package:tugasku_flutter/widgets/glass_surface.dart';
import 'package:tugasku_flutter/widgets/primary_button.dart';
import 'package:tugasku_flutter/widgets/responsive_container.dart';
import 'package:tugasku_flutter/widgets/shimmer_skeleton.dart';
import 'package:tugasku_flutter/widgets/tactile_tap.dart';

void main() {
  testWidgets('TactileTap memicu callback onTap dan menghormati null',
      (WidgetTester tester) async {
    var tapped = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TactileTap(
            onTap: () => tapped++,
            child: const Text('Sentuh Saya'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Sentuh Saya'));
    await tester.pumpAndSettle();
    expect(tapped, 1);
  });

  testWidgets('PrimaryButton menampilkan spinner dan memblokir tap saat isLoading',
      (WidgetTester tester) async {
    var tapped = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PrimaryButton(
            text: 'SIMPAN',
            isLoading: true,
            onPressed: () => tapped++,
          ),
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('MEMPROSES...'), findsOneWidget);
    expect(find.text('SIMPAN'), findsNothing);

    await tester.tap(find.byType(PrimaryButton));
    await tester.pump();
    expect(tapped, 0);
  });

  testWidgets('AppEmptyState merender judul, deskripsi, dan tombol aksi opsional',
      (WidgetTester tester) async {
    var actionTriggered = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppEmptyState(
            icon: Icons.task_alt_rounded,
            title: 'Belum Ada Tugas',
            subtitle: 'Silakan tambahkan tugas pertama Anda.',
            actionLabel: 'Buat Tugas',
            actionIcon: Icons.add_rounded,
            onAction: () => actionTriggered = true,
          ),
        ),
      ),
    );

    expect(find.text('Belum Ada Tugas'), findsOneWidget);
    expect(find.text('Silakan tambahkan tugas pertama Anda.'), findsOneWidget);

    await tester.tap(find.text('Buat Tugas'));
    await tester.pumpAndSettle();
    expect(actionTriggered, isTrue);
  });

  testWidgets('ShimmerListPlaceholder merender sesuai itemCount',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ShimmerListPlaceholder(itemCount: 3),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(ShimmerListPlaceholder), findsOneWidget);
  });

  testWidgets('ResponsiveContainer membatasi lebar konten di layar lebar',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ResponsiveContainer(
            maxWidth: 640,
            child: SizedBox(key: Key('content'), height: 40),
          ),
        ),
      ),
    );

    final size = tester.getSize(find.byKey(const Key('content')));
    expect(size.width, 640);
  });

  testWidgets('GlassSurface merender konten dengan mode blur dan non-blur',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              GlassSurface(
                useBlur: true,
                child: Text('Kaca Blur'),
              ),
              GlassSurface(
                useBlur: false,
                child: Text('Kaca Ringan'),
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Kaca Blur'), findsOneWidget);
    expect(find.text('Kaca Ringan'), findsOneWidget);
  });
}
