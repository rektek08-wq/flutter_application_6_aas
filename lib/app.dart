import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/catalog_provider.dart';
import 'providers/favorites_provider.dart';
import 'providers/my_listings_provider.dart';
import 'screens/auth_gate.dart';
import 'services/auth_service.dart';
import 'services/external_link_service.dart';
import 'services/favorite_service.dart';
import 'services/profile_service.dart';
import 'services/storage_service.dart';
import 'services/vehicle_service.dart';

/// Akar aplikasi: menyediakan service + provider dan tema "Heritage Garage".
class KlasikApp extends StatelessWidget {
  const KlasikApp({super.key});

  @override
  Widget build(BuildContext context) {
    final client = Supabase.instance.client;

    return MultiProvider(
      providers: <SingleChildWidget>[
        Provider<AuthService>(create: (_) => AuthService(client)),
        Provider<ProfileService>(create: (_) => ProfileService(client)),
        Provider<FavoriteService>(create: (_) => FavoriteService(client)),
        Provider<ExternalLinkService>(
          create: (_) => const ExternalLinkService(),
        ),
        Provider<StorageService>(create: (_) => StorageService(client)),
        Provider<VehicleService>(
          create: (context) =>
              VehicleService(client, context.read<StorageService>()),
        ),
        ChangeNotifierProvider<AuthProvider>(
          create: (context) => AuthProvider(
            context.read<AuthService>(),
            context.read<ProfileService>(),
          ),
        ),
        ChangeNotifierProvider<CatalogProvider>(
          create: (context) => CatalogProvider(context.read<VehicleService>()),
        ),
        ChangeNotifierProvider<MyListingsProvider>(
          create: (context) =>
              MyListingsProvider(context.read<VehicleService>()),
        ),
        ChangeNotifierProvider<FavoritesProvider>(
          create: (context) =>
              FavoritesProvider(context.read<FavoriteService>()),
        ),
      ],
      child: MaterialApp(
        title: 'Klasik',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: const AuthGate(),
      ),
    );
  }
}
