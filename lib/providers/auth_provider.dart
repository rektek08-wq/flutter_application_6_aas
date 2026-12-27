import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/profile.dart';
import '../services/auth_service.dart';
import '../services/profile_service.dart';
import '../utils/error_mapper.dart';
import '../utils/phone_utils.dart';

/// Hasil percobaan pendaftaran akun.
enum SignUpResult {
  /// Akun langsung masuk (konfirmasi email nonaktif).
  signedIn,

  /// Akun dibuat, tetapi pengguna harus memverifikasi email sebelum masuk.
  verificationRequired,

  /// Pendaftaran gagal; pesan ada di [AuthProvider.errorMessage].
  failed,
}

/// Status autentikasi dan profil pengguna yang sedang masuk.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._authService, this._profileService)
    : _user = _authService.currentUser {
    _authSubscription = _authService.onAuthStateChange.listen(
      _handleAuthStateChange,
    );
    if (_user != null) {
      unawaited(loadProfile());
    }
  }

  final AuthService _authService;
  final ProfileService _profileService;
  StreamSubscription<AuthState>? _authSubscription;

  User? _user;
  Profile? _profile;
  bool _isSubmitting = false;
  bool _isSavingProfile = false;
  bool _isProfileLoading = false;
  String? _errorMessage;
  String? _profileError;

  String? _profileLoadedFor;
  String? _profileLoadingFor;
  Future<void>? _profileLoadFuture;
  int _profileFetchId = 0;

  User? get user => _user;
  Profile? get profile => _profile;
  bool get isLoggedIn => _user != null;
  bool get isSubmitting => _isSubmitting;
  bool get isSavingProfile => _isSavingProfile;
  bool get isProfileLoading => _isProfileLoading;
  bool get hasCompleteProfile => _profile?.isComplete ?? false;
  String? get errorMessage => _errorMessage;
  String? get profileError => _profileError;

  void _handleAuthStateChange(AuthState state) {
    final nextUser = state.session?.user;
    if (nextUser?.id == _user?.id) return;

    _setUser(nextUser);
    if (nextUser != null) {
      unawaited(loadProfile());
    }
  }

  /// Mengganti pengguna aktif dan mengosongkan state profil milik pengguna lama.
  void _setUser(User? user) {
    _user = user;
    _profile = null;
    _profileError = null;
    _profileLoadedFor = null;
    _profileLoadingFor = null;
    _profileLoadFuture = null;
    _isProfileLoading = false;
    _profileFetchId++;
    notifyListeners();
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  void clearProfileError() {
    if (_profileError == null) return;
    _profileError = null;
    notifyListeners();
  }

  /// Mengembalikan `true` bila login berhasil.
  Future<bool> signIn({required String email, required String password}) async {
    if (_isSubmitting) return false;

    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _authService.signIn(email: email, password: password);
      final signedInUser = _authService.currentUser;
      if (signedInUser == null) return false;
      if (signedInUser.id != _user?.id) {
        _setUser(signedInUser);
      }
      // Profil dimuat sebelum layar login ditutup agar AuthGate bisa langsung
      // memilih antara "Lengkapi Profil" dan beranda.
      await loadProfile();
      return true;
    } catch (error) {
      _errorMessage = mapErrorToMessage(error);
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Mendaftarkan akun baru, lalu memuat profil yang dibuat trigger database.
  Future<SignUpResult> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    if (_isSubmitting) return SignUpResult.failed;

    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final signedIn = await _authService.signUp(
        email: email,
        password: password,
        fullName: fullName,
      );
      if (!signedIn) return SignUpResult.verificationRequired;

      final newUser = _authService.currentUser;
      if (newUser == null) return SignUpResult.verificationRequired;
      if (newUser.id != _user?.id) {
        _setUser(newUser);
      }
      await loadProfile();
      return SignUpResult.signedIn;
    } catch (error) {
      _errorMessage = mapErrorToMessage(error);
      return SignUpResult.failed;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Memuat profil pengguna aktif. Aman dipanggil berulang kali.
  Future<void> loadProfile({bool force = false}) {
    final user = _user;
    if (user == null) return Future<void>.value();

    if (!force) {
      if (_profileLoadedFor == user.id) return Future<void>.value();
      final inFlight = _profileLoadFuture;
      if (inFlight != null && _profileLoadingFor == user.id) return inFlight;
    }

    final future = _fetchProfile(user);
    _profileLoadFuture = future;
    _profileLoadingFor = user.id;
    return future;
  }

  Future<void> _fetchProfile(User user) async {
    final fetchId = ++_profileFetchId;
    _isProfileLoading = true;
    _profileError = null;
    notifyListeners();

    try {
      final loaded = await _profileService.fetchProfile(user.id);
      if (fetchId != _profileFetchId) return;
      _profile =
          loaded ?? Profile(id: user.id, fullName: _metadataFullName(user));
      _profileLoadedFor = user.id;
    } catch (error) {
      if (fetchId != _profileFetchId) return;
      _profileError = mapErrorToMessage(error);
    } finally {
      if (fetchId == _profileFetchId) {
        _isProfileLoading = false;
        _profileLoadFuture = null;
        _profileLoadingFor = null;
        notifyListeners();
      }
    }
  }

  /// Menyimpan profil (dipakai "Lengkapi Profil" dan "Edit Profil").
  /// Nomor WhatsApp dinormalkan ke format `62...` sebelum dikirim.
  Future<bool> saveProfile({
    required String fullName,
    required String city,
    required String whatsapp,
  }) async {
    final currentUser = _user;
    if (currentUser == null) {
      _profileError = 'Sesi kamu sudah berakhir. Silakan masuk kembali.';
      notifyListeners();
      return false;
    }
    if (_isSavingProfile) return false;

    _isSavingProfile = true;
    _profileError = null;
    notifyListeners();

    try {
      final normalized = normalizeWhatsAppNumber(whatsapp) ?? whatsapp.trim();
      final saved = await _profileService.saveProfile(
        userId: currentUser.id,
        fullName: fullName,
        city: city,
        whatsapp: normalized,
      );
      // Batalkan hasil fetch lama yang mungkin masih berjalan.
      _profileFetchId++;
      _isProfileLoading = false;
      _profileLoadFuture = null;
      _profileLoadingFor = null;
      _profile = saved;
      _profileLoadedFor = currentUser.id;
      return true;
    } catch (error) {
      _profileError = mapErrorToMessage(error);
      return false;
    } finally {
      _isSavingProfile = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    try {
      await _authService.signOut();
    } catch (_) {
      // Tetap bersihkan state lokal walau request sign out gagal.
    } finally {
      _errorMessage = null;
      _setUser(null);
    }
  }

  static String _metadataFullName(User user) {
    final value = user.userMetadata?['full_name'];
    return value is String ? value.trim() : '';
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}
