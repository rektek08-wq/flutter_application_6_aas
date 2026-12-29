import 'package:flutter_application_6_aas/utils/whatsapp_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('buildWhatsAppUri', () {
    test('membentuk tautan wa.me dengan nomor ternormalisasi', () {
      final uri = buildWhatsAppUri(
        phone: '0812-3456-7890',
        message: 'Halo, apakah "Toyota Corolla" masih tersedia?',
      );

      expect(uri, isNotNull);
      expect(uri!.scheme, 'https');
      expect(uri.host, 'wa.me');
      expect(uri.path, '/6281234567890');
      expect(
        uri.queryParameters['text'],
        'Halo, apakah "Toyota Corolla" masih tersedia?',
      );
      expect(uri.toString(), contains('text=Halo%2C'));
      expect(uri.toString(), contains('masih+tersedia'));
    });

    test('menerima nomor yang sudah berformat 62', () {
      final uri = buildWhatsAppUri(phone: '6281234567890', message: 'Halo');
      expect(uri!.path, '/6281234567890');
    });

    test('mengembalikan null untuk nomor kosong atau tidak valid', () {
      expect(buildWhatsAppUri(phone: '', message: 'Halo'), isNull);
      expect(buildWhatsAppUri(phone: '12345', message: 'Halo'), isNull);
    });
  });

  group('buildInquiryMessage', () {
    test('menyebut nama penjual, judul, dan harga', () {
      final message = buildInquiryMessage(
        title: 'Toyota Corolla 1983 Sedan',
        price: 125000000,
        sellerName: 'Budi Santoso',
      );

      expect(
        message,
        'Halo Budi Santoso, saya melihat iklan "Toyota Corolla 1983 Sedan" '
        '(Rp 125.000.000) di Klasik. Apakah kendaraan ini masih tersedia?',
      );
    });

    test('memakai sapaan umum bila nama penjual kosong', () {
      final message = buildInquiryMessage(
        title: 'Honda CB 1978',
        price: 45000000,
      );
      expect(message, startsWith('Halo, saya melihat iklan "Honda CB 1978"'));
    });
  });
}
