import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/app_theme.dart';
import '../utils/validators.dart';

/// Data yang diisi pada form profil.
class ProfileInput {
  const ProfileInput({
    required this.fullName,
    required this.city,
    required this.whatsapp,
  });

  final String fullName;
  final String city;
  final String whatsapp;
}

/// Form isian profil (nama lengkap, kota, WhatsApp) yang dipakai bersama oleh
/// layar "Lengkapi Profil" dan "Edit Profil".
class ProfileForm extends StatefulWidget {
  const ProfileForm({
    super.key,
    required this.initialFullName,
    required this.initialCity,
    required this.initialWhatsapp,
    required this.submitLabel,
    required this.submittingLabel,
    required this.isSubmitting,
    required this.onSubmit,
    this.errorMessage,
    this.onChanged,
    this.footer,
  });

  final String initialFullName;
  final String initialCity;
  final String initialWhatsapp;
  final String submitLabel;
  final String submittingLabel;
  final bool isSubmitting;

  /// Mengembalikan `true` bila penyimpanan berhasil.
  final Future<bool> Function(ProfileInput input) onSubmit;
  final String? errorMessage;
  final VoidCallback? onChanged;
  final Widget? footer;

  @override
  State<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<ProfileForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _cityController;
  late final TextEditingController _whatsappController;

  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialFullName);
    _cityController = TextEditingController(text: widget.initialCity);
    _whatsappController = TextEditingController(text: widget.initialWhatsapp);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _cityController.dispose();
    _whatsappController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (widget.isSubmitting) return;

    FocusScope.of(context).unfocus();
    final form = _formKey.currentState;
    if (form == null) return;

    if (!form.validate()) {
      setState(() => _autovalidateMode = AutovalidateMode.onUserInteraction);
      return;
    }

    await widget.onSubmit(
      ProfileInput(
        fullName: _nameController.text.trim(),
        city: _cityController.text.trim(),
        whatsapp: _whatsappController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Form(
      key: _formKey,
      autovalidateMode: _autovalidateMode,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TextFormField(
            controller: _nameController,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.words,
            maxLength: 80,
            autofillHints: const <String>[AutofillHints.name],
            decoration: const InputDecoration(
              labelText: 'Nama lengkap *',
              hintText: 'Contoh: Budi Santoso',
              prefixIcon: Icon(Icons.person_outline_rounded),
              counterText: '',
            ),
            validator: Validators.fullName,
            onChanged: (_) => widget.onChanged?.call(),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _cityController,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.words,
            maxLength: 60,
            autofillHints: const <String>[AutofillHints.addressCity],
            decoration: const InputDecoration(
              labelText: 'Kota *',
              hintText: 'Contoh: Yogyakarta',
              prefixIcon: Icon(Icons.location_on_outlined),
              counterText: '',
            ),
            validator: Validators.city,
            onChanged: (_) => widget.onChanged?.call(),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _whatsappController,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            autofillHints: const <String>[AutofillHints.telephoneNumber],
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-() ]')),
              LengthLimitingTextInputFormatter(20),
            ],
            decoration: const InputDecoration(
              labelText: 'Nomor WhatsApp *',
              hintText: 'Contoh: 0812-3456-7890',
              prefixIcon: Icon(Icons.chat_outlined),
              helperText:
                  'Boleh format 08xx atau 628xx — otomatis dirapikan ke 62...',
              helperMaxLines: 2,
            ),
            validator: Validators.whatsapp,
            onFieldSubmitted: (_) => _submit(),
            onChanged: (_) => widget.onChanged?.call(),
          ),
          if (widget.errorMessage != null) ...<Widget>[
            const SizedBox(height: 14),
            _FormError(message: widget.errorMessage!),
          ],
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: widget.isSubmitting ? null : _submit,
            icon: widget.isSubmitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: AppColors.heritageGreen,
                    ),
                  )
                : const Icon(Icons.check_rounded),
            label: Text(
              widget.isSubmitting ? widget.submittingLabel : widget.submitLabel,
            ),
          ),
          if (widget.footer != null) ...<Widget>[
            const SizedBox(height: 12),
            widget.footer!,
          ],
          const SizedBox(height: 8),
          Text(
            'Data ini tampil di iklanmu agar calon pembeli bisa menghubungimu.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.inkMuted,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _FormError extends StatelessWidget {
  const _FormError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.brickContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Icon(
            Icons.error_outline_rounded,
            size: 19,
            color: AppColors.onBrickContainer,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.onBrickContainer,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
