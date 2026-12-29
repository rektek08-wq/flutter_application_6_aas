import 'formatters.dart';
import 'phone_utils.dart';

/// Membuat tautan `wa.me` dengan pesan yang sudah terisi otomatis.
/// Mengembalikan `null` bila nomor tidak valid.
Uri? buildWhatsAppUri({required String phone, required String message}) {
  final number = normalizeWhatsAppNumber(phone);
  if (number == null) return null;

  return Uri.https('wa.me', '/$number', <String, String>{'text': message});
}

/// Pesan pembuka untuk penjual, menyebut judul dan harga iklan.
String buildInquiryMessage({
  required String title,
  required int price,
  String? sellerName,
}) {
  final name = (sellerName ?? '').trim();
  final greeting = name.isEmpty ? 'Halo' : 'Halo $name';
  return '$greeting, saya melihat iklan "$title" (${formatRupiah(price)}) '
      'di Klasik. Apakah kendaraan ini masih tersedia?';
}
