import 'package:flutter_application_6_aas/utils/phone_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('normalizeWhatsAppNumber', () {
    test('mengubah awalan 0 menjadi 62', () {
      expect(normalizeWhatsAppNumber('081234567890'), '6281234567890');
    });

    test('mengubah awalan 8 menjadi 62', () {
      expect(normalizeWhatsAppNumber('81234567890'), '6281234567890');
    });

    test('membersihkan spasi, tanda hubung, dan plus', () {
      expect(normalizeWhatsAppNumber('+62 812-3456-7890'), '6281234567890');
      expect(normalizeWhatsAppNumber('(0812) 3456 7890'), '6281234567890');
    });

    test('mempertahankan nomor yang sudah diawali 62', () {
      expect(normalizeWhatsAppNumber('6281234567890'), '6281234567890');
    });

    test('mengembalikan null untuk input kosong atau tidak valid', () {
      expect(normalizeWhatsAppNumber(''), isNull);
      expect(normalizeWhatsAppNumber('   '), isNull);
      expect(normalizeWhatsAppNumber('abc'), isNull);
      expect(normalizeWhatsAppNumber('0812'), isNull);
      expect(normalizeWhatsAppNumber('62812'), isNull);
      expect(normalizeWhatsAppNumber('1234567890123'), isNull);
    });

    test('isValidWhatsAppNumber konsisten dengan normalisasi', () {
      expect(isValidWhatsAppNumber('0812-3456-7890'), isTrue);
      expect(isValidWhatsAppNumber('12345'), isFalse);
    });
  });

  group('formatWhatsAppDisplay', () {
    test('merapikan nomor 62 menjadi format +62 yang mudah dibaca', () {
      expect(formatWhatsAppDisplay('6281234567890'), '+62 812-3456-7890');
      expect(formatWhatsAppDisplay('+62 812-3456-7890'), '+62 812-3456-7890');
    });

    test('mengembalikan string kosong untuk input kosong', () {
      expect(formatWhatsAppDisplay(''), '');
      expect(formatWhatsAppDisplay('   '), '');
    });
  });
}
