import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/profile_form.dart';
import '../../widgets/state_views.dart';

/// Layar ubah profil (nama lengkap, kota, WhatsApp). Di-pop dengan `true`
/// setelah berhasil disimpan.
class EditProfileScreen extends StatelessWidget {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final profile = auth.profile;
    final theme = Theme.of(context);

    if (profile == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Edit Profil')),
        body: const LoadingView(message: 'Memuat profil...'),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profil')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    'Perbarui data penjual yang tampil di iklanmu. Perubahan '
                    'berlaku untuk semua iklanmu.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.inkMuted,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 20),
                  ProfileForm(
                    key: ValueKey<String>(profile.id),
                    initialFullName: profile.fullName,
                    initialCity: profile.city,
                    initialWhatsapp: profile.whatsapp,
                    submitLabel: 'Simpan Perubahan',
                    submittingLabel: 'Menyimpan...',
                    isSubmitting: auth.isSavingProfile,
                    errorMessage: auth.profileError,
                    onChanged: auth.clearProfileError,
                    onSubmit: (input) async {
                      final messenger = ScaffoldMessenger.of(context);
                      final navigator = Navigator.of(context);
                      final saved = await auth.saveProfile(
                        fullName: input.fullName,
                        city: input.city,
                        whatsapp: input.whatsapp,
                      );
                      if (!saved) return false;

                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text('Profil berhasil diperbarui.'),
                        ),
                      );
                      navigator.pop(true);
                      return true;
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
