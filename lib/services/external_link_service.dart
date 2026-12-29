import 'package:url_launcher/url_launcher.dart';

/// Membuka tautan eksternal (mis. WhatsApp) di aplikasi atau browser bawaan.
///
/// Dibungkus service agar widget tidak bergantung langsung pada plugin dan
/// mudah diganti palsu saat pengujian.
class ExternalLinkService {
  const ExternalLinkService();

  Future<bool> openExternal(Uri uri) {
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
