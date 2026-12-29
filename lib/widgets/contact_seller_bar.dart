import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../models/vehicle.dart';
import '../models/vehicle_enums.dart';
import '../utils/whatsapp_utils.dart';

/// Bilah bawah pada layar detail untuk menghubungi penjual lewat WhatsApp.
///
/// Tidak tampil untuk pemilik iklan atau bila nomor WhatsApp penjual belum
/// valid. [launcher] diisi [ExternalLinkService.openExternal] dari layar.
class ContactSellerBar extends StatefulWidget {
  const ContactSellerBar({
    super.key,
    required this.vehicle,
    required this.isOwner,
    required this.launcher,
  });

  final Vehicle vehicle;
  final bool isOwner;
  final Future<bool> Function(Uri uri) launcher;

  @override
  State<ContactSellerBar> createState() => _ContactSellerBarState();
}

class _ContactSellerBarState extends State<ContactSellerBar> {
  bool _isOpening = false;

  Future<void> _openWhatsApp(Uri uri) async {
    if (_isOpening) return;
    setState(() => _isOpening = true);

    var opened = false;
    try {
      opened = await widget.launcher(uri);
    } catch (_) {
      opened = false;
    }
    if (!mounted) return;

    setState(() => _isOpening = false);
    if (!opened) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Tidak dapat membuka WhatsApp. Pastikan ada aplikasi atau '
            'browser yang bisa membuka tautan.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isOwner) return const SizedBox.shrink();

    final vehicle = widget.vehicle;
    final seller = vehicle.seller;
    final uri = buildWhatsAppUri(
      phone: seller?.whatsapp ?? '',
      message: buildInquiryMessage(
        title: vehicle.title,
        price: vehicle.price,
        sellerName: seller?.displayName,
      ),
    );
    // Nomor belum diisi/tidak valid: tombol tidak ditampilkan.
    if (uri == null) return const SizedBox.shrink();

    return Material(
      color: AppColors.surface,
      child: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.outlineVariant)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (vehicle.status == ListingStatus.terjual)
                const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Kendaraan ini sudah ditandai terjual. Kamu tetap bisa '
                    'menanyakan ketersediaan lain kepada penjual.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.inkMuted,
                      height: 1.35,
                    ),
                  ),
                ),
              FilledButton.icon(
                onPressed: _isOpening ? null : () => _openWhatsApp(uri),
                icon: _isOpening
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: AppColors.inkMuted,
                        ),
                      )
                    : const Icon(Icons.chat_rounded),
                label: Text(
                  _isOpening ? 'Membuka WhatsApp...' : 'Hubungi via WhatsApp',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
