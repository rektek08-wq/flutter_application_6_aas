// Uji asap untuk aplikasi Klasik saat konfigurasi Supabase belum diisi.

import 'package:flutter/material.dart';
import 'package:flutter_application_6_aas/screens/setup_required_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('SetupRequiredApp menampilkan panduan konfigurasi', (
    tester,
  ) async {
    await tester.pumpWidget(const SetupRequiredApp());

    expect(find.text('Konfigurasi Supabase belum lengkap'), findsOneWidget);
    expect(
      find.textContaining('flutter run --dart-define-from-file=env.json'),
      findsOneWidget,
    );
    expect(find.textContaining('service_role'), findsOneWidget);
  });

  testWidgets('SetupRequiredApp menampilkan detail error teknis', (
    tester,
  ) async {
    await tester.pumpWidget(const SetupRequiredApp(detail: 'Invalid API key'));

    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.textContaining('Invalid API key'), findsOneWidget);
  });
}
