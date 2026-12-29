import 'package:flutter_application_6_aas/models/profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Profile', () {
    test('fromJson membaca kolom dan menganggap profil lengkap', () {
      final profile = Profile.fromJson(<String, dynamic>{
        'id': 'user-1',
        'full_name': 'Budi Santoso',
        'city': 'Yogyakarta',
        'whatsapp': '6281234567890',
        'created_at': '2026-01-01T00:00:00Z',
      });

      expect(profile.id, 'user-1');
      expect(profile.fullName, 'Budi Santoso');
      expect(profile.city, 'Yogyakarta');
      expect(profile.whatsapp, '6281234567890');
      expect(profile.createdAt, isNotNull);
      expect(profile.isComplete, isTrue);
      expect(profile.displayName, 'Budi Santoso');
      expect(profile.initial, 'B');
    });

    test('isComplete false bila kota atau WhatsApp belum diisi', () {
      const noCity = Profile(
        id: 'u1',
        fullName: 'Budi Santoso',
        whatsapp: '6281234567890',
      );
      const noWhatsApp = Profile(
        id: 'u1',
        fullName: 'Budi Santoso',
        city: 'Yogyakarta',
      );
      const noName = Profile(
        id: 'u1',
        city: 'Yogyakarta',
        whatsapp: '6281234567890',
      );

      expect(noCity.isComplete, isFalse);
      expect(noWhatsApp.isComplete, isFalse);
      expect(noName.isComplete, isFalse);
    });

    test('displayName dan initial punya fallback aman', () {
      const empty = Profile(id: 'u1');

      expect(empty.displayName, 'Penjual');
      expect(empty.initial, 'P');
      expect(empty.isComplete, isFalse);
    });
  });
}
