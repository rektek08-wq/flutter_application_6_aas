import 'package:flutter/material.dart';

import '../screens/auth/login_screen.dart';
import 'state_views.dart';

/// Tampilan ajakan masuk untuk fitur yang butuh akun (favorit, iklan saya, profil).
class LoginPrompt extends StatelessWidget {
  const LoginPrompt({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  Future<void> _openLogin(BuildContext context) async {
    await Navigator.of(
      context,
      rootNavigator: true,
    ).push<bool>(MaterialPageRoute<bool>(builder: (_) => const LoginScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return MessageView(
      icon: icon,
      title: title,
      message: message,
      actions: <Widget>[
        FilledButton.icon(
          onPressed: () => _openLogin(context),
          icon: const Icon(Icons.login_rounded),
          label: const Text('Masuk'),
        ),
      ],
    );
  }
}
