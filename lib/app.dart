import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/app_theme.dart';
import 'providers/auth_provider.dart';
import 'screens/auth_gate.dart';
import 'services/auth_service.dart';
import 'services/profile_service.dart';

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
        ChangeNotifierProvider<AuthProvider>(
          create: (context) => AuthProvider(
            context.read<AuthService>(),
            context.read<ProfileService>(),
          ),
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
