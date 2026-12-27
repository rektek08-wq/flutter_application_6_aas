/// Profil publik penjual (tabel `profiles`). Terhubung 1-1 dengan `auth.users`.
class Profile {
  const Profile({
    required this.id,
    this.fullName = '',
    this.city = '',
    this.whatsapp = '',
    this.createdAt,
  });

  final String id;
  final String fullName;
  final String city;

  /// Nomor WhatsApp ternormalisasi format `62...` (kosong bila belum diisi).
  final String whatsapp;
  final DateTime? createdAt;

  bool get isComplete =>
      fullName.trim().isNotEmpty &&
      city.trim().isNotEmpty &&
      whatsapp.trim().isNotEmpty;

  String get displayName =>
      fullName.trim().isEmpty ? 'Penjual' : fullName.trim();

  String get initial {
    final name = displayName;
    return name.isEmpty ? 'P' : name.substring(0, 1).toUpperCase();
  }

  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      id: (json['id'] as String?) ?? '',
      fullName: (json['full_name'] as String?) ?? '',
      city: (json['city'] as String?) ?? '',
      whatsapp: (json['whatsapp'] as String?) ?? '',
      createdAt: DateTime.tryParse((json['created_at'] as String?) ?? ''),
    );
  }
}
