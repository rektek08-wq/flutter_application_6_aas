// Enum yang nilainya disimpan sebagai teks di PostgreSQL (lihat `supabase/schema.sql`).
// Setiap enum memiliki `value` (nilai DB) dan `label` (tampilan Indonesia).

enum VehicleCategory {
  mobil('mobil', 'Mobil Klasik', 'Mobil'),
  motor('motor', 'Motor Klasik', 'Motor');

  const VehicleCategory(this.value, this.label, this.shortLabel);

  final String value;
  final String label;
  final String shortLabel;

  static VehicleCategory fromValue(Object? value) =>
      VehicleCategory.values.firstWhere(
        (item) => item.value == value,
        orElse: () => VehicleCategory.mobil,
      );
}

enum Transmission {
  manual('manual', 'Manual'),
  otomatis('otomatis', 'Otomatis');

  const Transmission(this.value, this.label);

  final String value;
  final String label;

  static Transmission fromValue(Object? value) =>
      Transmission.values.firstWhere(
        (item) => item.value == value,
        orElse: () => Transmission.manual,
      );
}

enum DocumentStatus {
  lengkapHidup('lengkap_hidup', 'Lengkap Hidup'),
  lengkapPajakMati('lengkap_pajak_mati', 'Lengkap Pajak Mati'),
  suratSebelah('surat_sebelah', 'Surat Sebelah');

  const DocumentStatus(this.value, this.label);

  final String value;
  final String label;

  static DocumentStatus fromValue(Object? value) =>
      DocumentStatus.values.firstWhere(
        (item) => item.value == value,
        orElse: () => DocumentStatus.lengkapHidup,
      );
}

enum VehicleCondition {
  original('original', 'Original'),
  restorasi('restorasi', 'Restorasi'),
  bahan('bahan', 'Bahan');

  const VehicleCondition(this.value, this.label);

  final String value;
  final String label;

  static VehicleCondition fromValue(Object? value) =>
      VehicleCondition.values.firstWhere(
        (item) => item.value == value,
        orElse: () => VehicleCondition.original,
      );
}

enum ListingStatus {
  tersedia('tersedia', 'Tersedia'),
  terjual('terjual', 'Terjual');

  const ListingStatus(this.value, this.label);

  final String value;
  final String label;

  static ListingStatus fromValue(Object? value) =>
      ListingStatus.values.firstWhere(
        (item) => item.value == value,
        orElse: () => ListingStatus.tersedia,
      );
}
