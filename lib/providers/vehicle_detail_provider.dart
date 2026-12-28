import 'package:flutter/foundation.dart';

import '../models/vehicle.dart';
import '../services/vehicle_service.dart';
import '../utils/error_mapper.dart';

/// State layar detail kendaraan (dibuat per layar).
class VehicleDetailProvider extends ChangeNotifier {
  VehicleDetailProvider(this._vehicleService, this.vehicleId);

  final VehicleService _vehicleService;
  final String vehicleId;

  Vehicle? _vehicle;
  bool _isLoading = false;
  bool _notFound = false;
  String? _errorMessage;

  Vehicle? get vehicle => _vehicle;
  bool get isLoading => _isLoading;
  bool get notFound => _notFound;
  String? get errorMessage => _errorMessage;

  Future<void> load() async {
    if (_isLoading) return;

    _isLoading = true;
    _notFound = false;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _vehicleService.fetchVehicleById(vehicleId);
      if (result == null) {
        _vehicle = null;
        _notFound = true;
      } else {
        _vehicle = result;
      }
    } catch (error) {
      _errorMessage = mapErrorToMessage(error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
