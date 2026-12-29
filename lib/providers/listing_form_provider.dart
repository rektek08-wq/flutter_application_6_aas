import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../config/supabase_config.dart';
import '../models/vehicle.dart';
import '../models/vehicle_image.dart';
import '../services/vehicle_service.dart';
import '../utils/error_mapper.dart';

/// Foto yang sudah dipilih pengguna dan sudah dibaca ke memori.
class PickedPhoto {
  const PickedPhoto({
    required this.bytes,
    required this.contentType,
    required this.fileName,
  });

  final Uint8List bytes;
  final String contentType;
  final String fileName;

  int get sizeInBytes => bytes.lengthInBytes;

  VehiclePhotoUpload toUpload() =>
      VehiclePhotoUpload(bytes: bytes, contentType: contentType);
}

/// State form iklan untuk mode tambah maupun edit.
///
/// Foto terdiri dari foto lama yang dipertahankan (mode edit) dan foto baru
/// yang dipilih pengguna; totalnya harus 1–3 foto.
class ListingFormProvider extends ChangeNotifier {
  ListingFormProvider(
    this._vehicleService, {
    Vehicle? initialVehicle,
    ImagePicker? imagePicker,
  }) : _initialVehicle = initialVehicle,
       _imagePicker = imagePicker ?? ImagePicker() {
    if (initialVehicle != null) {
      _keptImages = initialVehicle.sortedImages;
    }
  }

  final VehicleService _vehicleService;
  final ImagePicker _imagePicker;
  final Vehicle? _initialVehicle;

  List<VehicleImage> _keptImages = <VehicleImage>[];
  final List<VehicleImage> _removedImages = <VehicleImage>[];
  final List<PickedPhoto> _newPhotos = <PickedPhoto>[];

  bool _isPickingPhoto = false;
  bool _isSubmitting = false;
  String? _photoError;
  String? _submitError;

  Vehicle? get initialVehicle => _initialVehicle;
  bool get isEditMode => _initialVehicle != null;

  /// Foto lama yang dipertahankan; indeks 0 menjadi sampul.
  List<VehicleImage> get keptImages =>
      List<VehicleImage>.unmodifiable(_keptImages);

  /// Foto baru yang akan diunggah setelah foto lama.
  List<PickedPhoto> get newPhotos => List<PickedPhoto>.unmodifiable(_newPhotos);

  int get totalPhotoCount => _keptImages.length + _newPhotos.length;
  bool get hasPhotos => totalPhotoCount > 0;
  int get remainingPhotoSlots =>
      SupabaseConfig.maxPhotosPerVehicle - totalPhotoCount;

  bool get isPickingPhoto => _isPickingPhoto;
  bool get isSubmitting => _isSubmitting;
  String? get photoError => _photoError;
  String? get submitError => _submitError;

  bool get canAddPhoto =>
      !_isPickingPhoto &&
      !_isSubmitting &&
      totalPhotoCount < SupabaseConfig.maxPhotosPerVehicle;
  bool get canSubmit => !_isSubmitting && !_isPickingPhoto;

  /// Memilih satu foto dari galeri, mengompresi lewat `image_picker`, lalu
  /// membaca byte-nya (aman untuk Android, iOS, dan web).
  Future<void> addPhoto() async {
    if (_isPickingPhoto || _isSubmitting) return;

    if (totalPhotoCount >= SupabaseConfig.maxPhotosPerVehicle) {
      _photoError =
          'Maksimal ${SupabaseConfig.maxPhotosPerVehicle} foto per kendaraan.';
      notifyListeners();
      return;
    }

    _isPickingPhoto = true;
    _photoError = null;
    notifyListeners();

    try {
      final file = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 82,
      );
      if (file == null) return; // Pengguna membatalkan pemilihan.

      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        _photoError = 'Foto tidak dapat dibaca. Coba pilih foto lain.';
        return;
      }
      if (bytes.lengthInBytes > SupabaseConfig.maxPhotoBytes) {
        _photoError = 'Ukuran foto melebihi 5 MB. Pilih foto lain.';
        return;
      }
      if (totalPhotoCount >= SupabaseConfig.maxPhotosPerVehicle) {
        _photoError =
            'Maksimal ${SupabaseConfig.maxPhotosPerVehicle} foto per kendaraan.';
        return;
      }

      _newPhotos.add(
        PickedPhoto(
          bytes: bytes,
          contentType: _resolveContentType(file),
          fileName: file.name,
        ),
      );
    } catch (_) {
      _photoError = 'Gagal mengambil foto dari galeri. Periksa izin galeri lalu coba lagi.';
    } finally {
      _isPickingPhoto = false;
      notifyListeners();
    }
  }

  /// Menghapus foto lama dari daftar. Baris & file baru benar-benar dihapus
  /// saat [submit] berhasil.
  void removeKeptImage(VehicleImage image) {
    if (_isSubmitting) return;

    final before = _keptImages.length;
    _keptImages.removeWhere((item) => item.id == image.id);
    if (_keptImages.length == before) return;

    _removedImages.add(image);
    _photoError = null;
    notifyListeners();
  }

  /// Menghapus foto baru berdasarkan indeksnya di [newPhotos].
  void removeNewPhoto(int index) {
    if (_isSubmitting) return;
    if (index < 0 || index >= _newPhotos.length) return;

    _newPhotos.removeAt(index);
    _photoError = null;
    notifyListeners();
  }

  /// Memastikan ada minimal 1 foto; bila tidak, set pesan error di bawah
  /// daftar foto. Mengembalikan `true` bila foto tersedia.
  bool validatePhotos() {
    if (hasPhotos) return true;
    _photoError = 'Tambahkan minimal 1 foto kendaraan.';
    notifyListeners();
    return false;
  }

  void clearPhotoError() {
    if (_photoError == null) return;
    _photoError = null;
    notifyListeners();
  }

  void clearSubmitError() {
    if (_submitError == null) return;
    _submitError = null;
    notifyListeners();
  }

  /// Menyimpan iklan (tambah atau edit). Mengembalikan [Vehicle] terbaru,
  /// atau `null` bila gagal (detail error ada di [submitError]).
  Future<Vehicle?> submit({
    required String userId,
    required VehicleDraft draft,
  }) async {
    if (_isSubmitting) return null;
    if (!validatePhotos()) return null;

    if (totalPhotoCount > SupabaseConfig.maxPhotosPerVehicle) {
      _photoError =
          'Maksimal ${SupabaseConfig.maxPhotosPerVehicle} foto per kendaraan.';
      notifyListeners();
      return null;
    }

    _isSubmitting = true;
    _submitError = null;
    notifyListeners();

    try {
      final newUploads = _newPhotos.map((photo) => photo.toUpload()).toList();
      final initial = _initialVehicle;
      if (initial == null) {
        return await _vehicleService.createVehicle(
          sellerId: userId,
          draft: draft,
          photos: newUploads,
        );
      }
      return await _vehicleService.updateVehicle(
        vehicleId: initial.id,
        sellerId: userId,
        draft: draft,
        keptImages: _keptImages,
        removedImages: _removedImages,
        newPhotos: newUploads,
      );
    } catch (error) {
      _submitError = mapErrorToMessage(error);
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  String _resolveContentType(XFile file) {
    const allowed = <String>{'image/jpeg', 'image/png', 'image/webp'};
    final mime = file.mimeType?.toLowerCase();
    if (mime != null && allowed.contains(mime)) return mime;

    final name = file.name.toLowerCase();
    if (name.endsWith('.png')) return 'image/png';
    if (name.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }
}
