import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_theme.dart';
import '../providers/auth_provider.dart';
import '../widgets/state_views.dart';
import 'main_shell.dart';
import 'profile/complete_profile_screen.dart';

/// Menentukan layar pertama berdasarkan status autentikasi dan kelengkapan
/// profil:
/// - tamu -> beranda (katalog publik),
/// - sudah masuk tetapi profil belum lengkap -> "Lengkapi Profil",
/// - sudah masuk dan profil lengkap -> beranda.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (!auth.isLoggedIn) return const MainShell();

    if (auth.profile == null) {
      if (auth.profileError != null && !auth.isProfileLoading) {
        return _ProfileLoadError(message: auth.profileError!);
      }
      return const Scaffold(
        body: SafeArea(child: LoadingView(message: 'Menyiapkan akunmu...')),
      );
    }

    if (!auth.hasCompleteProfile) {
      return CompleteProfileScreen(profile: auth.profile!);
    }

    return const MainShell();
  }
}

class _ProfileLoadError extends StatelessWidget {
  const _ProfileLoadError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Klasik')),
      body: SafeArea(
        child: MessageView(
          icon: Icons.cloud_off_rounded,
          iconColor: AppColors.brick,
          iconBackground: AppColors.brickContainer,
          title: 'Gagal memuat profil',
          message: message,
          actions: <Widget>[
            FilledButton.icon(
              onPressed: () => auth.loadProfile(force: true),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba Lagi'),
            ),
            OutlinedButton.icon(
              onPressed: () => auth.signOut(),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Keluar'),
            ),
          ],
        ),
      ),
    );
  }
}
