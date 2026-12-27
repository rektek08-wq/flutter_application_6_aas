import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/app_theme.dart';
import '../../models/profile.dart';
import '../../providers/auth_provider.dart';
import '../../utils/phone_utils.dart';
import '../../widgets/login_prompt.dart';
import '../../widgets/state_views.dart';
import 'edit_profile_screen.dart';

/// Tab "Profil": menampilkan akun & data penjual, tombol edit profil, dan
/// tombol keluar.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _confirmSignOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Kamu perlu masuk kembali untuk memasang atau mengelola iklan.',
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
    final user = auth.user;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profil')),
        body: const LoginPrompt(
          icon: Icons.person_outline_rounded,
          title: 'Masuk ke Akunmu',
          message:
              'Masuk untuk memasang iklan, menyimpan favorit, dan mengelola '
              'profilmu.',
        ),
      );
    }

    final profile = auth.profile;
    if (profile == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profil')),
        body: const LoadingView(message: 'Memuat profil...'),
      );
    }

    final theme = Theme.of(context);
    final email = user.email ?? 'Tanpa email';

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: RefreshIndicator(
        color: AppColors.heritageGreen,
        onRefresh: () => context.read<AuthProvider>().loadProfile(force: true),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          physics: const AlwaysScrollableScrollPhysics(),
          children: <Widget>[
            _IdentityCard(profile: profile, email: email),
            const SizedBox(height: 14),
            _ProfileDetailsCard(profile: profile),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () =>
                  Navigator.of(context, rootNavigator: true).push<bool>(
                    MaterialPageRoute<bool>(
                      builder: (_) => const EditProfileScreen(),
                    ),
                  ),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Edit Profil'),
            ),
            if (auth.profileError != null) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                auth.profileError!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.brick,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => _confirmSignOut(context),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Keluar'),
            ),
            const SizedBox(height: 18),
            Text(
              'Tarik ke bawah untuk memuat ulang profil dari server.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IdentityCard extends StatelessWidget {
  const _IdentityCard({required this.profile, required this.email});

  final Profile profile;
  final String email;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = profile.displayName;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: <Widget>[
            CircleAvatar(
              radius: 28,
              backgroundColor: AppColors.primaryContainer,
              child: Text(
                profile.initial,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.heritageGreen,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.inkMuted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: const <Widget>[
                      Icon(
                        Icons.verified_user_outlined,
                        size: 14,
                        color: AppColors.availableFg,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Sudah masuk',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.availableFg,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileDetailsCard extends StatelessWidget {
  const _ProfileDetailsCard({required this.profile});

  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final whatsapp = formatWhatsAppDisplay(profile.whatsapp);

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Data Penjual',
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            const Text(
              'Tampil di halaman detail iklanmu.',
              style: TextStyle(fontSize: 12.5, color: AppColors.inkMuted),
            ),
            const SizedBox(height: 14),
            _DetailRow(
              icon: Icons.person_outline_rounded,
              label: 'Nama lengkap',
              value: profile.displayName,
            ),
            const Divider(height: 22),
            _DetailRow(
              icon: Icons.location_on_outlined,
              label: 'Kota',
              value: profile.city.trim().isEmpty ? 'Belum diisi' : profile.city,
            ),
            const Divider(height: 22),
            _DetailRow(
              icon: Icons.chat_outlined,
              label: 'WhatsApp',
              value: whatsapp.isEmpty ? 'Belum diisi' : whatsapp,
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, size: 19, color: AppColors.brass),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.inkMuted,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
