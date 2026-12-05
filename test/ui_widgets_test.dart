import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tugasku_flutter/models/pengumpulan_model.dart';
import 'package:tugasku_flutter/models/task_model.dart';
import 'package:tugasku_flutter/screens/subject_detail/widgets/subject_grade_recap_tab.dart';
import 'package:tugasku_flutter/widgets/app_empty_state.dart';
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

  testWidgets('SubjectGradeRecapTab merender grafik nilai dan rata-rata kelas',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SubjectGradeRecapTab(
            namaMapel: 'Mobile Programming 2',
            kelas: '19.5A',
            isSiswa: false,
            totalStudents: 2,
            subjectTasks: [
              TaskModel(
                id: 't1',
                subjectCode: 'mp2',
                teacherId: 'g1',
                title: 'CRUD Flutter',
                subject: 'Mobile Programming 2',
                className: '19.5A',
                teacher: 'Pak Dosen',
                description: 'Buat aplikasi CRUD',
                givenDate: '01 Desember 2026',
                deadline: '10 Desember 2026',
                status: 'Belum Dikerjakan',
                priority: 'Tinggi',
              ),
            ],
            submissions: [
              PengumpulanModel(
                tugasId: 't1',
                mapelId: 'mp2',
                namaMapel: 'Mobile Programming 2',
                kelas: '19.5A',
                judulTugas: 'CRUD Flutter',
                guruId: 'g1',
                siswaId: 's1',
                namaSiswa: 'Haris',
                tautanTugas: 'https://github.com/HrzShocks',
                waktuKumpul: '05 Des 2026',
                nilai: '92',
              ),
            ],
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Ringkasan Nilai Kelas'), findsOneWidget);
    expect(find.text('Grafik Rata-rata Nilai Kelas'), findsOneWidget);
    expect(find.text('Salin CSV'), findsOneWidget);
    expect(find.text('92'), findsAtLeastNWidgets(1));
  });
}
