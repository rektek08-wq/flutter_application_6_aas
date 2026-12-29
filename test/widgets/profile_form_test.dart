import 'package:flutter/material.dart';
import 'package:flutter_application_6_aas/config/app_theme.dart';
import 'package:flutter_application_6_aas/widgets/profile_form.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: child,
      ),
    ),
  );
}

Future<void> _tapSubmit(WidgetTester tester, String label) async {
  final finder = find.text(label);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('ProfileForm menolak isian kosong', (tester) async {
    var called = false;
    await tester.pumpWidget(
      _wrap(
        ProfileForm(
          initialFullName: '',
          initialCity: '',
          initialWhatsapp: '',
          submitLabel: 'Simpan',
          submittingLabel: 'Menyimpan...',
          isSubmitting: false,
          onSubmit: (input) async {
            called = true;
            return true;
          },
        ),
      ),
    );

    await _tapSubmit(tester, 'Simpan');

    expect(called, isFalse);
    expect(find.text('Nama lengkap wajib diisi.'), findsOneWidget);
    expect(find.text('Kota wajib diisi.'), findsOneWidget);
    expect(find.text('Nomor WhatsApp wajib diisi.'), findsOneWidget);
  });

  testWidgets('ProfileForm mengirim isian yang sudah di-pre-fill', (
    tester,
  ) async {
    ProfileInput? received;
    await tester.pumpWidget(
      _wrap(
        ProfileForm(
          initialFullName: 'Budi Santoso',
          initialCity: 'Yogyakarta',
          initialWhatsapp: '081234567890',
          submitLabel: 'Simpan Perubahan',
          submittingLabel: 'Menyimpan...',
          isSubmitting: false,
          onSubmit: (input) async {
            received = input;
            return true;
          },
        ),
      ),
    );

    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('Yogyakarta'), findsOneWidget);
    expect(find.text('081234567890'), findsOneWidget);

    await _tapSubmit(tester, 'Simpan Perubahan');

    expect(received, isNotNull);
    expect(received!.fullName, 'Budi Santoso');
    expect(received!.city, 'Yogyakarta');
    expect(received!.whatsapp, '081234567890');
  });

  testWidgets('ProfileForm menampilkan error dan status menyimpan', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        ProfileForm(
          initialFullName: 'Budi Santoso',
          initialCity: 'Yogyakarta',
          initialWhatsapp: '6281234567890',
          submitLabel: 'Simpan',
          submittingLabel: 'Menyimpan...',
          isSubmitting: true,
          errorMessage: 'Koneksi terputus.',
          onSubmit: (input) async => false,
        ),
      ),
    );

    expect(find.text('Koneksi terputus.'), findsOneWidget);
    expect(find.text('Menyimpan...'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
  });
}
