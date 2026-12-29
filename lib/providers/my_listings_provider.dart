import 'package:flutter/foundation.dart';

import '../models/vehicle.dart';
import '../models/vehicle_enums.dart';
import '../services/vehicle_service.dart';
import '../utils/error_mapper.dart';

/// State daftar "Iklan Saya": memuat iklan milik pengguna, mengubah status,
/// dan menghapus iklan.
class MyListingsProvider extends ChangeNotifier {
  MyListingsProvider(this._vehicleService);

  final VehicleService _vehicleService;

  List<Vehicle> _vehicles = const <Vehicle>[];
  String? _sellerId;
  bool _isLoading = false;
  bool _hasLoadedOnce = false;
  String? _errorMessage;
  final Set<String> _busyIds = <String>{};
  int _fetchId = 0;

  List<Vehicle> get vehicles => _vehicles;
  String? get sellerId => _sellerId;
  bool get isLoading => _isLoading;
  bool get hasLoadedOnce => _hasLoadedOnce;
  String? get errorMessage => _errorMessage;
  bool isBusy(String vehicleId) => _busyIds.contains(vehicleId);

  /// Memuat iklan milik [sellerId]. Data milik pengguna lain dibuang lebih
  /// dulu agar tidak sempat tampil.
  Future<void> load({required String sellerId, bool force = false}) async {
    if (_sellerId != sellerId) {
      _sellerId = sellerId;
      _vehicles = const <Vehicle>[];
      _hasLoadedOnce = false;
      _errorMessage = null;
      _isLoading = false;
      _busyIds.clear();
      _fetchId++;
    }
    if (_isLoading) return;
    if (_hasLoadedOnce && !force) return;

    final fetchId = ++_fetchId;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _vehicleService.fetchMyVehicles(sellerId);
      if (fetchId != _fetchId) return;
      _vehicles = result;
      _hasLoadedOnce = true;
    } catch (error) {
      if (fetchId != _fetchId) return;
      _errorMessage = mapErrorToMessage(error);
    } finally {
      if (fetchId == _fetchId) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> refresh({required String sellerId}) =>
      load(sellerId: sellerId, force: true);

  /// Mengosongkan state, mis. saat pengguna keluar dari akun.
  void clear() {
    _fetchId++;
    _sellerId = null;
    _vehicles = const <Vehicle>[];
    _isLoading = false;
    _hasLoadedOnce = false;
    _errorMessage = null;
    _busyIds.clear();
    notifyListeners();
  }

  /// Mengganti satu iklan di daftar dengan versi terbarunya (hasil edit).
  void replaceVehicle(Vehicle updated) {
    final index = _vehicles.indexWhere((item) => item.id == updated.id);
    if (index == -1) return;

    final next = List<Vehicle>.of(_vehicles);
    next[index] = updated;
    _vehicles = next;
    notifyListeners();
  }

  /// Menandai iklan "Terjual" atau mengembalikannya ke "Tersedia".
  /// Mengembalikan pesan error, atau `null` bila berhasil.
  Future<String?> toggleStatus(Vehicle vehicle) async {
    if (_busyIds.contains(vehicle.id)) return null;

    final target = vehicle.status == ListingStatus.tersedia
        ? ListingStatus.terjual
        : ListingStatus.tersedia;

    _busyIds.add(vehicle.id);
    notifyListeners();
    try {
      await _vehicleService.setListingStatus(
        vehicleId: vehicle.id,
        status: target,
      );
      final index = _vehicles.indexWhere((item) => item.id == vehicle.id);
      if (index != -1) {
        final next = List<Vehicle>.of(_vehicles);
        next[index] = next[index].copyWith(status: target);
        _vehicles = next;
      }
      return null;
    } catch (error) {
      return mapErrorToMessage(error);
    } finally {
      _busyIds.remove(vehicle.id);
      notifyListeners();
    }
  }

  /// Menghapus iklan beserta fotonya. Mengembalikan pesan error, atau `null`
  /// bila berhasil.
  Future<String?> deleteListing(String vehicleId) async {
    if (_busyIds.contains(vehicleId)) return null;

    _busyIds.add(vehicleId);
    notifyListeners();
    try {
      await _vehicleService.deleteVehicle(vehicleId);
      _vehicles = _vehicles
          .where((item) => item.id != vehicleId)
          .toList(growable: false);
      return null;
    } catch (error) {
      return mapErrorToMessage(error);
    } finally {
      _busyIds.remove(vehicleId);
      notifyListeners();
    }
  }
}
