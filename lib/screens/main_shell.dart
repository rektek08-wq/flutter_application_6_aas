import 'package:flutter/material.dart';

import 'profile/profile_screen.dart';

/// Kerangka utama tahap awal: baru berisi layar Profil (alur Auth & Profil).
/// Tab katalog, iklan, dan favorit ditambahkan pada tahap berikutnya.
class MainShell extends StatelessWidget {
  const MainShell({super.key});

  @override
  Widget build(BuildContext context) {
    return const ProfileScreen();
  }
}
