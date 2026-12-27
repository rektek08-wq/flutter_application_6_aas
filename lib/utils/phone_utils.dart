final RegExp _whatsappRegex = RegExp(r'^62[0-9]{8,13}$');
final RegExp _nonDigits = RegExp(r'[^0-9]');

/// Menormalkan nomor WhatsApp Indonesia ke format internasional `62...`.
///
/// Contoh: `0812-3456-7890`, `+62 812 3456 7890`, dan `81234567890`
/// semuanya menjadi `6281234567890`. Mengembalikan `null` bila tidak valid.
String? normalizeWhatsAppNumber(String raw) {
  var digits = raw.replaceAll(_nonDigits, '');
  if (digits.isEmpty) return null;

  if (digits.startsWith('0')) {
    digits = '62${digits.substring(1)}';
  } else if (digits.startsWith('8')) {
    digits = '62$digits';
  }

  if (!_whatsappRegex.hasMatch(digits)) return null;
  return digits;
}

bool isValidWhatsAppNumber(String raw) => normalizeWhatsAppNumber(raw) != null;

/// Menampilkan nomor WhatsApp dalam format ramah, mis. `6281234567890`
/// menjadi `+62 812-3456-7890`.
String formatWhatsAppDisplay(String raw) {
  final digits = raw.replaceAll(_nonDigits, '');
  if (digits.isEmpty) return '';
  if (!digits.startsWith('62')) return '+$digits';

  final local = digits.substring(2);
  if (local.length <= 3) return '+62 $local';

  final first = local.substring(0, 3);
  final rest = local.substring(3);
  if (rest.length <= 4) return '+62 $first-$rest';

  final second = rest.substring(0, 4);
  final last = rest.substring(4);
  return '+62 $first-$second-$last';
}
