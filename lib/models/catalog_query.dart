import '../utils/formatters.dart';
import 'vehicle_enums.dart';

/// Pilihan urutan katalog.
enum CatalogSort {
  terbaru('Terbaru'),
  hargaTerendah('Harga Terendah'),
  hargaTertinggi('Harga Tertinggi'),
  tahunTerbaru('Tahun Terbaru'),
  tahunTerlama('Tahun Terlama');

  const CatalogSort(this.label);

  final String label;
}

const Object _unset = Object();

/// Kriteria pencarian, filter, dan urutan katalog yang dikirim ke Supabase.
class CatalogQuery {
  const CatalogQuery({
    this.keyword = '',
    this.category,
    this.status,
    this.condition,
    this.minPrice,
    this.maxPrice,
    this.minYear,
    this.maxYear,
    this.sort = CatalogSort.terbaru,
  });

  final String keyword;
  final VehicleCategory? category;
  final ListingStatus? status;
  final VehicleCondition? condition;
  final int? minPrice;
  final int? maxPrice;
  final int? minYear;
  final int? maxYear;
  final CatalogSort sort;

  /// Kata kunci yang aman dikirim ke ekspresi `or` PostgREST: hanya huruf,
  /// angka, dan spasi. Karakter seperti koma, kurung, kutip, atau wildcard
  /// dibuang agar tidak bisa merusak/menyalahgunakan sintaks filter.
  String get sanitizedKeyword {
    final cleaned = keyword
        .replaceAll(RegExp(r'[^A-Za-z0-9]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return cleaned;
  }

  bool get hasKeyword => sanitizedKeyword.isNotEmpty;

  /// Jumlah kelompok filter aktif (di luar kata kunci dan urutan).
  int get activeFilterCount {
    var count = 0;
    if (category != null) count++;
    if (status != null) count++;
    if (condition != null) count++;
    if (minPrice != null || maxPrice != null) count++;
    if (minYear != null || maxYear != null) count++;
    return count;
  }

  /// `true` bila ada kata kunci atau filter yang mempersempit hasil.
  bool get hasConstraints => hasKeyword || activeFilterCount > 0;

  String get priceRangeLabel {
    final min = minPrice;
    final max = maxPrice;
    if (min != null && max != null) {
      return 'Harga ${formatRupiah(min)} – ${formatRupiah(max)}';
    }
    if (min != null) return 'Harga ≥ ${formatRupiah(min)}';
    if (max != null) return 'Harga ≤ ${formatRupiah(max)}';
    return '';
  }

  String get yearRangeLabel {
    final min = minYear;
    final max = maxYear;
    if (min != null && max != null) return 'Tahun $min–$max';
    if (min != null) return 'Tahun ≥ $min';
    if (max != null) return 'Tahun ≤ $max';
    return '';
  }

  /// Menyalin query. Untuk field nullable, kirim `null` untuk menghapus
  /// filter; jangan kirim parameter itu bila ingin mempertahankan nilainya.
  CatalogQuery copyWith({
    String? keyword,
    Object? category = _unset,
    Object? status = _unset,
    Object? condition = _unset,
    Object? minPrice = _unset,
    Object? maxPrice = _unset,
    Object? minYear = _unset,
    Object? maxYear = _unset,
    CatalogSort? sort,
  }) {
    return CatalogQuery(
      keyword: keyword ?? this.keyword,
      category: identical(category, _unset)
          ? this.category
          : category as VehicleCategory?,
      status: identical(status, _unset)
          ? this.status
          : status as ListingStatus?,
      condition: identical(condition, _unset)
          ? this.condition
          : condition as VehicleCondition?,
      minPrice: identical(minPrice, _unset) ? this.minPrice : minPrice as int?,
      maxPrice: identical(maxPrice, _unset) ? this.maxPrice : maxPrice as int?,
      minYear: identical(minYear, _unset) ? this.minYear : minYear as int?,
      maxYear: identical(maxYear, _unset) ? this.maxYear : maxYear as int?,
      sort: sort ?? this.sort,
    );
  }

  /// Menghapus semua filter kategori/status/kondisi/rentang, tetapi tetap
  /// mempertahankan kata kunci dan urutan.
  CatalogQuery withoutFilters() {
    return CatalogQuery(keyword: keyword, sort: sort);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is CatalogQuery &&
            other.keyword == keyword &&
            other.category == category &&
            other.status == status &&
            other.condition == condition &&
            other.minPrice == minPrice &&
            other.maxPrice == maxPrice &&
            other.minYear == minYear &&
            other.maxYear == maxYear &&
            other.sort == sort;
  }

  @override
  int get hashCode => Object.hash(
    keyword,
    category,
    status,
    condition,
    minPrice,
    maxPrice,
    minYear,
    maxYear,
    sort,
  );
}
