import 'package:flutter/foundation.dart';

import '../models/vehicle.dart';
import '../services/favorite_service.dart';
import '../utils/error_mapper.dart';

/// State favorit pengguna: daftar kendaraan favorit, status ikon hati,
/// dan aksi simpan/hapus.
class FavoritesProvider extends ChangeNotifier {
  FavoritesProvider(this._favoriteService);

  final FavoriteService _favoriteService;

  List<Vehicle> _vehicles = const <Vehicle>[];
  Set<String> _favoriteIds = <String>{};
  String? _userId;
  bool _isLoading = false;
  bool _hasLoadedOnce = false;
  String? _errorMessage;
  final Set<String> _busyIds = <String>{};
  int _fetchId = 0;

  /// Permintaan pemuatan yang sedang berjalan, agar pemanggil lain (mis.
  /// alur favorit setelah login) bisa menunggu hasil yang sama.
  Future<void>? _inflight;
  bool _disposed = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  List<Vehicle> get vehicles => _vehicles;
  String? get userId => _userId;
  bool get isLoading => _isLoading;
  bool get hasLoadedOnce => _hasLoadedOnce;
  String? get errorMessage => _errorMessage;
  int get count => _favoriteIds.length;

  bool isFavorite(String vehicleId) => _favoriteIds.contains(vehicleId);
  bool isBusy(String vehicleId) => _busyIds.contains(vehicleId);

  /// Memuat favorit milik [userId]. Data pengguna lain dibuang lebih dulu
  /// agar tidak sempat tampil. Bila pemuatan untuk pengguna yang sama masih
  /// berjalan, Future yang sama ditunggu.
  Future<void> load({required String userId, bool force = false}) {
    if (_userId != userId) {
      _userId = userId;
      _vehicles = const <Vehicle>[];
      _favoriteIds = <String>{};
      _hasLoadedOnce = false;
      _errorMessage = null;
      _isLoading = false;
      _inflight = null;
      _busyIds.clear();
      _fetchId++;
    }
    final inflight = _inflight;
    if (inflight != null) return inflight;
    if (_hasLoadedOnce && !force) return Future<void>.value();

    return _fetch();
  }

  /// Memuat ulang favorit dari server (mis. pull-to-refresh).
  Future<void> refresh({required String userId}) {
    return load(userId: userId, force: true);
  }

  Future<void> _fetch() {
    final future = _fetchInternal();
    _inflight = future;
    return future.whenComplete(() {
      if (identical(_inflight, future)) _inflight = null;
    });
  }

  Future<void> _fetchInternal() async {
    final userId = _userId;
    if (userId == null) return;

    final fetchId = ++_fetchId;
    _isLoading = true;
    _errorMessage = null;
    _notify();

    try {
      final result = await _favoriteService.fetchFavoriteVehicles(userId);
      if (fetchId != _fetchId) return;
      _vehicles = result;
      _favoriteIds = result.map((vehicle) => vehicle.id).toSet();
      _hasLoadedOnce = true;
    } catch (error) {
      if (fetchId != _fetchId) return;
      _errorMessage = mapErrorToMessage(error);
    } finally {
      if (fetchId == _fetchId) {
        _isLoading = false;
        _notify();
      }
    }
  }

  /// Mengosongkan state, mis. saat pengguna keluar dari akun.
  void clear() {
    _fetchId++;
    _inflight = null;
    _userId = null;
    _vehicles = const <Vehicle>[];
    _favoriteIds = <String>{};
    _isLoading = false;
    _hasLoadedOnce = false;
    _errorMessage = null;
    _busyIds.clear();
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    _fetchId++;
    _inflight = null;
    super.dispose();
  }

  /// Menyimpan atau menghapus [vehicle] dari favorit secara optimistis.
  /// Mengembalikan pesan error, atau `null` bila berhasil.
  Future<String?> toggle(Vehicle vehicle) async {
    final userId = _userId;
    if (userId == null) {
      return 'Sesi kamu sudah berakhir. Silakan masuk kembali.';
    }
    if (_busyIds.contains(vehicle.id)) return null;

    final wasFavorite = _favoriteIds.contains(vehicle.id);
    _busyIds.add(vehicle.id);

    // Optimistis: ikon hati langsung berubah.
    final optimistic = Set<String>.of(_favoriteIds);
    if (wasFavorite) {
      optimistic.remove(vehicle.id);
    } else {
      optimistic.add(vehicle.id);
    }
    _favoriteIds = optimistic;
    _notify();

    try {
      if (wasFavorite) {
        await _favoriteService.removeFavorite(
          userId: userId,
          vehicleId: vehicle.id,
        );
        // Pastikan state akhir konsisten walau ada fetch yang selesai
        // bersamaan selama request berjalan.
        if (_userId == userId) {
          _favoriteIds = Set<String>.of(_favoriteIds)..remove(vehicle.id);
          _vehicles = _vehicles
              .where((item) => item.id != vehicle.id)
              .toList(growable: false);
        }
      } else {
        await _favoriteService.addFavorite(
          userId: userId,
          vehicleId: vehicle.id,
        );
        if (_userId == userId) {
          _favoriteIds = Set<String>.of(_favoriteIds)..add(vehicle.id);
          final alreadyListed = _vehicles.any((item) => item.id == vehicle.id);
          if (!alreadyListed) {
            _vehicles = <Vehicle>[vehicle, ..._vehicles];
          }
        }
      }
      return null;
    } catch (error) {
      if (_userId == userId) {
        // Kembalikan status ikon hati untuk kendaraan ini saja.
        final reverted = Set<String>.of(_favoriteIds);
        if (wasFavorite) {
          reverted.add(vehicle.id);
        } else {
          reverted.remove(vehicle.id);
        }
        _favoriteIds = reverted;
      }
      return mapErrorToMessage(error);
    } finally {
      _busyIds.remove(vehicle.id);
      _notify();
    }
  }
}
