import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_theme.dart';
import '../providers/auth_provider.dart';
import '../providers/favorites_provider.dart';
import 'catalog/catalog_screen.dart';
import 'favorites/favorites_screen.dart';
import 'listing/listing_flow.dart';
import 'listing/my_listings_screen.dart';
import 'profile/profile_screen.dart';

/// Kerangka utama setelah login/tamu: 4 tab + tombol "Pasang Iklan".
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;
  String? _activeUserId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Sinkronkan data favorit dengan pengguna aktif: muat saat masuk,
    // bersihkan saat keluar agar data pengguna lain tidak tertinggal.
    final userId = context.watch<AuthProvider>().user?.id;
    if (userId == _activeUserId) return;
    _activeUserId = userId;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final favorites = context.read<FavoritesProvider>();
      if (userId == null) {
        favorites.clear();
      } else {
        favorites.load(userId: userId);
      }
    });
  }

  void _goToCatalog() {
    setState(() => _selectedIndex = 0);
  }

  List<NavigationDestination> _buildDestinations(int favoriteCount) {
    final showBadge = favoriteCount > 0;
    final badgeLabel = favoriteCount > 99 ? '99+' : '$favoriteCount';
    return <NavigationDestination>[
      const NavigationDestination(
        icon: Icon(Icons.storefront_outlined),
        selectedIcon: Icon(Icons.storefront),
        label: 'Katalog',
      ),
      NavigationDestination(
        icon: Badge(
          isLabelVisible: showBadge,
          backgroundColor: AppColors.brick,
          textColor: Colors.white,
          label: Text(badgeLabel),
          child: const Icon(Icons.favorite_border_rounded),
        ),
        selectedIcon: Badge(
          isLabelVisible: showBadge,
          backgroundColor: AppColors.brick,
          textColor: Colors.white,
          label: Text(badgeLabel),
          child: const Icon(Icons.favorite_rounded),
        ),
        label: 'Favorit',
      ),
      const NavigationDestination(
        icon: Icon(Icons.sell_outlined),
        selectedIcon: Icon(Icons.sell_rounded),
        label: 'Iklan Saya',
      ),
      const NavigationDestination(
        icon: Icon(Icons.person_outline_rounded),
        selectedIcon: Icon(Icons.person_rounded),
        label: 'Profil',
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final showFab = _selectedIndex == 0 || _selectedIndex == 2;
    final userId = context.watch<AuthProvider>().user?.id;
    final favoriteCount = userId == null
        ? 0
        : context.watch<FavoritesProvider>().count;

    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: <Widget>[
          const CatalogScreen(),
          FavoritesScreen(onBrowseCatalog: _goToCatalog),
          const MyListingsScreen(),
          const ProfileScreen(),
        ],
      ),
      floatingActionButton: showFab
          ? FloatingActionButton.extended(
              onPressed: () => startCreateListingFlow(context),
              backgroundColor: AppColors.heritageGreen,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Pasang Iklan',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
          if (index == 1) {
            final currentUserId = context.read<AuthProvider>().user?.id;
            if (currentUserId != null) {
              unawaited(
                context.read<FavoritesProvider>().refresh(
                  userId: currentUserId,
                ),
              );
            }
          }
        },
        destinations: _buildDestinations(favoriteCount),
      ),
    );
  }
}
