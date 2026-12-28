import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/catalog_query.dart';
import '../models/vehicle.dart';
import '../models/vehicle_enums.dart';
import '../services/vehicle_service.dart';
import '../utils/error_mapper.dart';

/// State katalog kendaraan: daftar, kriteria pencarian/filter/urutan,
/// loading, error, dan status pernah dimuat.
class CatalogProvider extends ChangeNotifier {
  CatalogProvider(this._vehicleService);

  /// Jeda sebelum permintaan pencarian dikirim saat pengguna mengetik.
  static const Duration searchDebounce = Duration(milliseconds: 350);

  final VehicleService _vehicleService;

  List<Vehicle> _vehicles = const <Vehicle>[];
  CatalogQuery _query = const CatalogQuery();
  bool _isLoading = false;
  bool _hasLoadedOnce = false;
  String? _errorMessage;
  Timer? _searchTimer;

  /// ID permintaan terbaru; respons permintaan lama diabaikan agar hasil
  /// pencarian yang lebih baru tidak tertimpa.
  int _fetchId = 0;
  bool _disposed = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  List<Vehicle> get vehicles => _vehicles;
  CatalogQuery get query => _query;
  bool get isLoading => _isLoading;
  bool get hasLoadedOnce => _hasLoadedOnce;
  String? get errorMessage => _errorMessage;
  int get activeFilterCount => _query.activeFilterCount;

  /// Memuat katalog. Pemanggilan ulang diabaikan kecuali [force] = true
  /// (mis. pull-to-refresh atau retry).
  Future<void> load({bool force = false}) async {
    if (!force && (_isLoading || _hasLoadedOnce)) return;
    await _fetch();
  }

  Future<void> refresh() => _fetch();

  Future<void> _fetch({bool dropListOnError = false}) async {
    final fetchId = ++_fetchId;
    _isLoading = true;
    _errorMessage = null;
    _notify();

    try {
      final result = await _vehicleService.fetchVehicles(query: _query);
      if (fetchId != _fetchId) return;
      _vehicles = result;
      _hasLoadedOnce = true;
    } catch (error) {
      if (fetchId != _fetchId) return;
      _errorMessage = mapErrorToMessage(error);
      // Saat kriteria berubah, daftar lama tidak relevan lagi dengan filter
      // baru; kosongkan agar ErrorView tampil dengan tombol coba lagi.
      if (dropListOnError) {
        _vehicles = const <Vehicle>[];
        _hasLoadedOnce = true;
      }
    } finally {
      if (fetchId == _fetchId) {
        _isLoading = false;
        _notify();
      }
    }
  }

  /// Memperbarui kata kunci pencarian. Permintaan ke server ditunda sebentar
  /// agar tidak memanggil API di setiap ketikan; menghapus kata kunci
  /// langsung memuat ulang.
  void setKeyword(String keyword) {
    if (keyword == _query.keyword) return;
    _query = _query.copyWith(keyword: keyword);
    _notify();

    _searchTimer?.cancel();
    if (keyword.trim().isEmpty) {
      _searchTimer = null;
      unawaited(_fetch(dropListOnError: true));
      return;
    }
    _searchTimer = Timer(searchDebounce, () {
      _searchTimer = null;
      unawaited(_fetch(dropListOnError: true));
    });
  }

  /// Mengirim pencarian sekarang juga (mis. tombol cari di keyboard).
  Future<void> submitSearch() {
    _searchTimer?.cancel();
    _searchTimer = null;
    return _fetch(dropListOnError: true);
  }

  void clearKeyword() {
    _searchTimer?.cancel();
    _searchTimer = null;
    if (_query.keyword.isEmpty) return;
    _query = _query.copyWith(keyword: '');
    _notify();
    unawaited(_fetch(dropListOnError: true));
  }

  /// Mengganti seluruh kriteria (mis. hasil dari bottom sheet filter).
  void applyQuery(CatalogQuery next) {
    if (next == _query) return;
    _searchTimer?.cancel();
    _searchTimer = null;
    _query = next;
    _notify();
    unawaited(_fetch(dropListOnError: true));
  }

  void setSort(CatalogSort sort) {
    applyQuery(_query.copyWith(sort: sort));
  }

  void setCategory(VehicleCategory? category) {
    applyQuery(_query.copyWith(category: category));
  }

  void setStatus(ListingStatus? status) {
    applyQuery(_query.copyWith(status: status));
  }

  void setCondition(VehicleCondition? condition) {
    applyQuery(_query.copyWith(condition: condition));
  }

  /// Menghapus semua filter (kategori/status/kondisi/rentang), tetapi kata
  /// kunci pencarian dan urutan tetap dipertahankan.
  void clearFilters() {
    applyQuery(_query.withoutFilters());
  }

  /// Menghapus semua filter, kata kunci, dan urutan kembali ke default.
  void resetAll() {
    _searchTimer?.cancel();
    _searchTimer = null;
    applyQuery(const CatalogQuery());
  }

  @override
  void dispose() {
    _disposed = true;
    _searchTimer?.cancel();
    super.dispose();
  }
}
