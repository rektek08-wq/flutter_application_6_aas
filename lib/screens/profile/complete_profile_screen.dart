import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/app_theme.dart';
import '../../models/profile.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/profile_form.dart';

/// Layar wajib setelah mendaftar/masuk bila profil belum lengkap.
/// Ditampilkan oleh [AuthGate] sebagai beranda, sehingga tidak punya tombol
/// kembali; pengguna bisa melengkapinya atau keluar dari akun.
class CompleteProfileScreen extends StatelessWidget {
  const CompleteProfileScreen({super.key, required this.profile});

  final Profile profile;

  Future<void> _confirmSignOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Profil belum lengkap. Kamu bisa melengkapinya nanti setelah masuk '
          'kembali.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    await context.read<AuthProvider>().signOut();
    messenger.showSnackBar(
      const SnackBar(content: Text('Kamu telah keluar dari akun.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final theme = Theme.of(context);
    final email = auth.user?.email ?? '';

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Lengkapi Profil'),
        actions: <Widget>[
          IconButton(
            onPressed: () => _confirmSignOut(context),
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.primaryContainer,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: <Widget>[
                        Container(
                          width: 48,
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.heritageGreen,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.person_add_alt_1_rounded,
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'Satu langkah lagi',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.onPrimaryContainer,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                email.isEmpty
                                    ? 'Lengkapi nama, kota, dan nomor WhatsApp '
                                          'sebelum memasang iklan.'
                                    : 'Akun $email sudah aktif. Lengkapi nama, '
                                          'kota, dan nomor WhatsApp sebelum '
                                          'memasang iklan.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppColors.onPrimaryContainer,
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  ProfileForm(
                    key: ValueKey<String>(profile.id),
                    initialFullName: profile.fullName,
                    initialCity: profile.city,
                    initialWhatsapp: profile.whatsapp,
                    submitLabel: 'Simpan & Lanjutkan',
                    submittingLabel: 'Menyimpan...',
                    isSubmitting: auth.isSavingProfile,
                    errorMessage: auth.profileError,
                    onChanged: auth.clearProfileError,
                    onSubmit: (input) async {
                      final messenger = ScaffoldMessenger.of(context);
                      final saved = await auth.saveProfile(
                        fullName: input.fullName,
                        city: input.city,
                        whatsapp: input.whatsapp,
                      );
                      if (saved) {
                        messenger.showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Profil lengkap. Selamat datang di Klasik!',
                            ),
                          ),
                        );
                      }
                      return saved;
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
