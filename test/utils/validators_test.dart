import 'package:flutter_application_6_aas/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Validators.email', () {
    test('menolak kosong dan format salah', () {
      expect(Validators.email(null), isNotNull);
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('bukan-email'), isNotNull);
      expect(Validators.email('a@b'), isNotNull);
    });

    test('menerima email valid', () {
      expect(Validators.email('penjual@klasik.id'), isNull);
      expect(Validators.email('  penjual@klasik.id  '), isNull);
    });
  });

  group('Validators.password', () {
    test('minimal 8 karakter', () {
      expect(Validators.password(''), isNotNull);
      expect(Validators.password('1234567'), isNotNull);
      expect(Validators.password('12345678'), isNull);
    });
  });

  group('Validators.confirmPassword', () {
    test('wajib diisi dan harus sama dengan password', () {
      expect(Validators.confirmPassword('', 'rahasia123'), isNotNull);
      expect(Validators.confirmPassword('rahasia124', 'rahasia123'), isNotNull);
      expect(Validators.confirmPassword('rahasia123', 'rahasia123'), isNull);
    });
  });

  group('Validators form iklan', () {
    test('title 5-100 karakter', () {
      expect(Validators.title(''), isNotNull);
      expect(Validators.title('Mini'), isNotNull);
      expect(Validators.title('Mini Cooper'), isNull);
      expect(Validators.title('a' * 101), isNotNull);
    });

    test('year antara 1900 dan tahun berjalan', () {
      final now = DateTime(2026, 12, 22);
      expect(Validators.year('', now: now), isNotNull);
      expect(Validators.year('abc', now: now), isNotNull);
      expect(Validators.year('1899', now: now), isNotNull);
      expect(Validators.year('2027', now: now), isNotNull);
      expect(Validators.year('1900', now: now), isNull);
      expect(Validators.year('1983', now: now), isNull);
      expect(Validators.year('2026', now: now), isNull);
    });

    test('price harus angka positif', () {
      expect(Validators.price(''), isNotNull);
      expect(Validators.price('0'), isNotNull);
      expect(Validators.price('-5'), isNotNull);
      expect(Validators.price('seratus'), isNotNull);
      expect(Validators.price('125000000'), isNull);
    });

    test('engineCapacity 50-20000 cc', () {
      expect(Validators.engineCapacity(''), isNotNull);
      expect(Validators.engineCapacity('49'), isNotNull);
      expect(Validators.engineCapacity('20001'), isNotNull);
      expect(Validators.engineCapacity('50'), isNull);
      expect(Validators.engineCapacity('1587'), isNull);
      expect(Validators.engineCapacity('20000'), isNull);
    });

    test('city 2-60 karakter', () {
      expect(Validators.city(''), isNotNull);
      expect(Validators.city('Y'), isNotNull);
      expect(Validators.city('Yogyakarta'), isNull);
      expect(Validators.city('a' * 61), isNotNull);
    });

    test('description 20-2000 karakter', () {
      expect(Validators.description(''), isNotNull);
      expect(Validators.description('terlalu pendek'), isNotNull);
      expect(Validators.description('Mesin sehat, surat lengkap.'), isNull);
      expect(Validators.description('a' * 2001), isNotNull);
    });

    test('whatsapp memakai normalisasi nomor', () {
      expect(Validators.whatsapp(''), isNotNull);
      expect(Validators.whatsapp('12345'), isNotNull);
      expect(Validators.whatsapp('0812-3456-7890'), isNull);
    });
  });
}
