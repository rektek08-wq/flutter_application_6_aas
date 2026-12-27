import 'package:flutter/material.dart';

import '../config/app_theme.dart';

/// Aplikasi minimal yang tampil bila `env.json` / dart-define belum diisi,
/// agar pengguna mendapat panduan jelas alih-alih layar error.
class SetupRequiredApp extends StatelessWidget {
  const SetupRequiredApp({super.key, this.detail});

  final String? detail;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Klasik',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: SetupRequiredScreen(detail: detail),
    );
  }
}

class SetupRequiredScreen extends StatelessWidget {
  const SetupRequiredScreen({super.key, this.detail});

  final String? detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
          children: <Widget>[
            Center(
              child: Container(
                width: 76,
                height: 76,
                decoration: const BoxDecoration(
                  color: AppColors.brassContainer,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.settings_ethernet_rounded,
                  size: 36,
                  color: AppColors.onBrassContainer,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Konfigurasi Supabase belum lengkap',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Aplikasi Klasik membutuhkan URL project dan publishable key '
              'Supabase sebelum bisa dijalankan.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.inkMuted,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            const Card(
              child: Padding(
                padding: EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _SetupStep(
                      number: '1',
                      text: 'Salin file env.example.json menjadi env.json di root proyek.',
                    ),
                    SizedBox(height: 14),
                    _SetupStep(
                      number: '2',
                      text:
                          'Isi SUPABASE_URL dan SUPABASE_PUBLISHABLE_KEY dari '
                          'Supabase Dashboard → Project Settings → API Keys.',
                    ),
                    SizedBox(height: 14),
                    _SetupStep(number: '3', text: 'Jalankan ulang aplikasi:'),
                    SizedBox(height: 8),
                    _CodeBlock('flutter run --dart-define-from-file=env.json'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Card(
              color: AppColors.brickContainer,
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(
                      Icons.gpp_maybe_outlined,
                      color: AppColors.onBrickContainer,
                      size: 20,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Jangan pernah menaruh service_role / secret key di '
                        'kode Flutter. Cukup publishable key (atau anon key lama).',
                        style: TextStyle(
                          color: AppColors.onBrickContainer,
                          fontSize: 13,
                          height: 1.4,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (detail != null && detail!.trim().isNotEmpty) ...<Widget>[
              const SizedBox(height: 16),
              Text(
                'Detail teknis: ${detail!.trim()}',
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: AppColors.inkMuted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SetupStep extends StatelessWidget {
  const _SetupStep({required this.number, required this.text});

  final String number;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.primaryContainer,
            shape: BoxShape.circle,
          ),
          child: Text(
            number,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: AppColors.heritageGreen,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 14,
                height: 1.45,
                color: AppColors.ink,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CodeBlock extends StatelessWidget {
  const _CodeBlock(this.code);

  final String code;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: SelectableText(
        code,
        style: const TextStyle(
          fontFamily: 'monospace',
          fontSize: 12.5,
          color: AppColors.heritageGreen,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
