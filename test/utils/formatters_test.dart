import 'package:flutter_application_6_aas/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('formatRupiah memakai pemisah ribuan Indonesia', () {
    expect(formatRupiah(0), 'Rp 0');
    expect(formatRupiah(125000000), 'Rp 125.000.000');
    expect(formatRupiah(1250), 'Rp 1.250');
  });

  test('formatCc menambahkan satuan cc', () {
    expect(formatCc(1250), '1.250 cc');
    expect(formatCc(150), '150 cc');
  });

  test('formatTanggal memakai nama bulan Indonesia', () {
    expect(formatTanggal(DateTime(2026, 12, 22)), '22 Des 2026');
    expect(formatTanggal(DateTime(2026, 5, 1)), '1 Mei 2026');
    expect(formatTanggal(DateTime(2025, 8, 17)), '17 Agu 2025');
  });
}
