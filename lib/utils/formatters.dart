import 'package:intl/intl.dart';

final NumberFormat _decimalFormat = NumberFormat.decimalPattern('id_ID');

const List<String> _bulanSingkat = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

/// Format Rupiah tanpa desimal, mis. `125000000` -> `Rp 125.000.000`.
String formatRupiah(int amount) {
  final sign = amount < 0 ? '-' : '';
  return '${sign}Rp ${_decimalFormat.format(amount.abs())}';
}

/// Format angka dengan pemisah ribuan Indonesia, mis. `1250` -> `1.250`.
String formatRibuan(int value) => _decimalFormat.format(value);

/// Format kapasitas mesin, mis. `1250` -> `1.250 cc`.
String formatCc(int cc) => '${_decimalFormat.format(cc)} cc';

/// Format tanggal singkat berbahasa Indonesia, mis. `22 Des 2026`.
String formatTanggal(DateTime date) {
  final local = date.toLocal();
  return '${local.day} ${_bulanSingkat[local.month - 1]} ${local.year}';
}
