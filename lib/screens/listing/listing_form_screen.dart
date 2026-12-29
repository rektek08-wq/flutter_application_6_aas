import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../config/app_theme.dart';
import '../../config/supabase_config.dart';
import '../../models/vehicle.dart';
import '../../models/vehicle_enums.dart';
import '../../providers/auth_provider.dart';
import '../../providers/listing_form_provider.dart';
import '../../services/vehicle_service.dart';
import '../../utils/formatters.dart';
import '../../utils/validators.dart';
import '../../widgets/vehicle_photo.dart';

/// Layar tambah/edit iklan dengan dukungan 1–3 foto.
/// Bila [vehicle] diberikan, form masuk mode edit dengan data terisi.
class ListingFormScreen extends StatelessWidget {
  const ListingFormScreen({super.key, this.vehicle});

  final Vehicle? vehicle;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ListingFormProvider>(
      create: (context) => ListingFormProvider(
        context.read<VehicleService>(),
        initialVehicle: vehicle,
      ),
      child: _ListingFormView(initialVehicle: vehicle),
    );
  }
}

class _ListingFormView extends StatefulWidget {
  const _ListingFormView({this.initialVehicle});

  final Vehicle? initialVehicle;

  @override
  State<_ListingFormView> createState() => _ListingFormViewState();
}

class _ListingFormViewState extends State<_ListingFormView> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _yearController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _ccController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  VehicleCategory _category = VehicleCategory.mobil;
  Transmission _transmission = Transmission.manual;
  DocumentStatus _documentStatus = DocumentStatus.lengkapHidup;
  VehicleCondition _condition = VehicleCondition.original;
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;

  @override
  void initState() {
    super.initState();
    final vehicle = widget.initialVehicle;
    if (vehicle != null) {
      _titleController.text = vehicle.title;
      _yearController.text = vehicle.year.toString();
      _priceController.text = vehicle.price.toString();
      _cityController.text = vehicle.city;
      _ccController.text = vehicle.cc.toString();
      _descriptionController.text = vehicle.description;
      _category = vehicle.category;
      _transmission = vehicle.transmission;
      _documentStatus = vehicle.documentStatus;
      _condition = vehicle.condition;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _yearController.dispose();
    _priceController.dispose();
    _cityController.dispose();
    _ccController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final form = _formKey.currentState;
    if (form == null) return;

    final isFormValid = form.validate();
    if (!isFormValid) {
      setState(() => _autovalidateMode = AutovalidateMode.onUserInteraction);
    }

    final provider = context.read<ListingFormProvider>();
    final hasPhotos = provider.validatePhotos();
    if (!isFormValid || !hasPhotos) {
      if (!hasPhotos) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Tambahkan minimal 1 foto kendaraan terlebih dahulu.',
            ),
          ),
        );
      }
      return;
    }

    final user = context.read<AuthProvider>().user;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sesi kamu sudah berakhir. Silakan masuk kembali.'),
        ),
      );
      return;
    }

    // Nilai numerik sudah lolos validasi sehingga aman di-parse.
    final draft = VehicleDraft(
      title: _titleController.text,
      category: _category,
      year: int.parse(_yearController.text.trim()),
      price: int.parse(_priceController.text.trim()),
      city: _cityController.text,
      cc: int.parse(_ccController.text.trim()),
      transmission: _transmission,
      documentStatus: _documentStatus,
      condition: _condition,
      description: _descriptionController.text,
    );

    final isEdit = provider.isEditMode;
    final saved = await provider.submit(userId: user.id, draft: draft);
    if (!mounted) return;

    if (saved != null) {
      Navigator.of(context).pop(saved);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          provider.submitError ??
              (isEdit
                  ? 'Gagal menyimpan perubahan. Coba lagi.'
                  : 'Gagal memasang iklan. Coba lagi.'),
        ),
      ),
    );
  }

  ButtonStyle _segmentedStyle() {
    return ButtonStyle(
      visualDensity: VisualDensity.compact,
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        return states.contains(WidgetState.selected)
            ? AppColors.primaryContainer
            : AppColors.surface;
      }),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        return states.contains(WidgetState.selected)
            ? AppColors.onPrimaryContainer
            : AppColors.inkMuted;
      }),
      side: const WidgetStatePropertyAll<BorderSide>(
        BorderSide(color: AppColors.outlineVariant),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ListingFormProvider>();
    final theme = Theme.of(context);
    final isEdit = provider.isEditMode;

    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit Iklan' : 'Pasang Iklan')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          autovalidateMode: _autovalidateMode,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
            children: <Widget>[
              Text(
                isEdit
                    ? 'Perbarui data kendaraan klasikmu. Kolom bertanda * wajib diisi.'
                    : 'Lengkapi data kendaraan klasikmu. Kolom bertanda * wajib diisi.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.inkMuted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),
              const _SectionHeader(
                step: '1',
                title: 'Foto Kendaraan',
                subtitle: 'Pilih 1–3 foto yang jelas. Foto pertama menjadi sampul di katalog.',
              ),
              const SizedBox(height: 12),
              _PhotoPicker(provider: provider),
              const SizedBox(height: 26),
              const _SectionHeader(
                step: '2',
                title: 'Informasi Kendaraan',
                subtitle: 'Data utama yang tampil pada kartu katalog.',
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _titleController,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.sentences,
                maxLength: 100,
                decoration: const InputDecoration(
                  labelText: 'Judul iklan *',
                  hintText: 'Contoh: Toyota Corolla 1983 Sedan',
                  prefixIcon: Icon(Icons.title_rounded),
                  counterText: '',
                ),
                validator: Validators.title,
              ),
              const SizedBox(height: 16),
              const _FieldLabel('Kategori *'),
              SegmentedButton<VehicleCategory>(
                segments: const <ButtonSegment<VehicleCategory>>[
                  ButtonSegment<VehicleCategory>(
                    value: VehicleCategory.mobil,
                    label: Text('Mobil Klasik'),
                  ),
                  ButtonSegment<VehicleCategory>(
                    value: VehicleCategory.motor,
                    label: Text('Motor Klasik'),
                  ),
                ],
                selected: <VehicleCategory>{_category},
                onSelectionChanged: (selection) {
                  setState(() => _category = selection.first);
                },
                showSelectedIcon: false,
                style: _segmentedStyle(),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _yearController,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                decoration: const InputDecoration(
                  labelText: 'Tahun *',
                  hintText: 'Contoh: 1983',
                  prefixIcon: Icon(Icons.calendar_today_outlined),
                ),
                validator: Validators.year,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _priceController,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(12),
                ],
                decoration: const InputDecoration(
                  labelText: 'Harga (Rp) *',
                  hintText: 'Contoh: 125000000',
                  prefixIcon: Icon(Icons.payments_outlined),
                ),
                validator: Validators.price,
              ),
              const SizedBox(height: 6),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _priceController,
                builder: (context, value, child) {
                  final parsed = int.tryParse(value.text);
                  final hasValue = parsed != null && parsed > 0;
                  return Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Text(
                      hasValue
                          ? 'Tampil di katalog sebagai ${formatRupiah(parsed)}'
                          : 'Masukkan angka saja, tanpa titik atau koma.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: hasValue
                            ? AppColors.heritageGreen
                            : AppColors.inkMuted,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _cityController,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.words,
                maxLength: 60,
                decoration: const InputDecoration(
                  labelText: 'Kota lokasi kendaraan *',
                  hintText: 'Contoh: Yogyakarta',
                  prefixIcon: Icon(Icons.location_on_outlined),
                  counterText: '',
                ),
                validator: Validators.city,
              ),
              const SizedBox(height: 26),
              const _SectionHeader(
                step: '3',
                title: 'Spesifikasi Klasik',
                subtitle: 'Detail khas kendaraan klasik yang dicari pembeli.',
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _ccController,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(5),
                ],
                decoration: const InputDecoration(
                  labelText: 'Kapasitas mesin (cc) *',
                  hintText: 'Contoh: 1587',
                  prefixIcon: Icon(Icons.speed_rounded),
                  suffixText: 'cc',
                ),
                validator: Validators.engineCapacity,
              ),
              const SizedBox(height: 16),
              const _FieldLabel('Transmisi *'),
              SegmentedButton<Transmission>(
                segments: const <ButtonSegment<Transmission>>[
                  ButtonSegment<Transmission>(
                    value: Transmission.manual,
                    label: Text('Manual'),
                  ),
                  ButtonSegment<Transmission>(
                    value: Transmission.otomatis,
                    label: Text('Otomatis'),
                  ),
                ],
                selected: <Transmission>{_transmission},
                onSelectionChanged: (selection) {
                  setState(() => _transmission = selection.first);
                },
                showSelectedIcon: false,
                style: _segmentedStyle(),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<DocumentStatus>(
                initialValue: _documentStatus,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Status surat *',
                  prefixIcon: Icon(Icons.article_outlined),
                ),
                items: <DropdownMenuItem<DocumentStatus>>[
                  for (final item in DocumentStatus.values)
                    DropdownMenuItem<DocumentStatus>(
                      value: item,
                      child: Text(item.label),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _documentStatus = value);
                  }
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<VehicleCondition>(
                initialValue: _condition,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Kondisi kendaraan *',
                  prefixIcon: Icon(Icons.verified_outlined),
                ),
                items: <DropdownMenuItem<VehicleCondition>>[
                  for (final item in VehicleCondition.values)
                    DropdownMenuItem<VehicleCondition>(
                      value: item,
                      child: Text(item.label),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _condition = value);
                  }
                },
              ),
              const SizedBox(height: 26),
              const _SectionHeader(
                step: '4',
                title: 'Deskripsi',
                subtitle: 'Ceritakan kondisi, riwayat perawatan, dan kelengkapan surat.',
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _descriptionController,
                minLines: 4,
                maxLines: 8,
                maxLength: 2000,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi iklan *',
                  hintText: 'Contoh: Mesin sehat, pajak hidup, body original, surat lengkap...',
                  alignLabelWithHint: true,
                ),
                validator: Validators.description,
              ),
              const SizedBox(height: 18),
              if (provider.submitError != null) ...<Widget>[
                _InlineError(message: provider.submitError!),
                const SizedBox(height: 14),
              ],
              FilledButton.icon(
                onPressed: provider.canSubmit ? _submit : null,
                icon: provider.isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: AppColors.heritageGreen,
                        ),
                      )
                    : Icon(isEdit ? Icons.save_rounded : Icons.check_rounded),
                label: Text(
                  provider.isSubmitting
                      ? (isEdit
                            ? 'Menyimpan Perubahan...'
                            : 'Memasang Iklan...')
                      : (isEdit ? 'Simpan Perubahan' : 'Pasang Iklan'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PhotoPicker extends StatelessWidget {
  const _PhotoPicker({required this.provider});

  final ListingFormProvider provider;

  @override
  Widget build(BuildContext context) {
    final keptImages = provider.keptImages;
    final newPhotos = provider.newPhotos;
    final isLocked = provider.isSubmitting || provider.isPickingPhoto;
    final canAddMore =
        provider.totalPhotoCount < SupabaseConfig.maxPhotosPerVehicle;

    final tiles = <Widget>[
      for (var i = 0; i < keptImages.length; i++)
        _PhotoTile(
          badge: i == 0 ? 'Foto Utama' : 'Foto ${i + 1}',
          caption: 'Foto tersimpan',
          image: VehiclePhoto(
            storagePath: keptImages[i].storagePath,
            borderRadius: BorderRadius.circular(14),
          ),
          onRemove: isLocked
              ? null
              : () => provider.removeKeptImage(keptImages[i]),
        ),
      for (var i = 0; i < newPhotos.length; i++)
        _PhotoTile(
          badge: 'Foto Baru',
          caption:
              '${newPhotos[i].fileName} • ${(newPhotos[i].sizeInBytes / 1024).toStringAsFixed(0)} KB',
          image: Image.memory(
            newPhotos[i].bytes,
            fit: BoxFit.cover,
            gaplessPlayback: true,
          ),
          onRemove: isLocked ? null : () => provider.removeNewPhoto(i),
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (provider.totalPhotoCount == 0)
          _EmptyPhotoSlot(
            isLoading: provider.isPickingPhoto,
            onTap: () => provider.addPhoto(),
          )
        else
          SizedBox(
            height: 152,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: tiles.length + (canAddMore ? 1 : 0),
              separatorBuilder: (context, index) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                if (index < tiles.length) return tiles[index];
                return _AddPhotoTile(
                  isLoading: provider.isPickingPhoto,
                  onTap: () => provider.addPhoto(),
                );
              },
            ),
          ),
        const SizedBox(height: 10),
        Row(
          children: <Widget>[
            Text(
              '${provider.totalPhotoCount} / ${SupabaseConfig.maxPhotosPerVehicle} foto',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.heritageGreen,
              ),
            ),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Foto pertama menjadi sampul di katalog.',
                style: TextStyle(fontSize: 12, color: AppColors.inkMuted),
              ),
            ),
          ],
        ),
        if (provider.photoError != null)
          Padding(
            padding: const EdgeInsets.only(top: 8, left: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Icon(
                  Icons.error_outline_rounded,
                  size: 16,
                  color: AppColors.brick,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    provider.photoError!,
                    style: const TextStyle(
                      color: AppColors.brick,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          const Padding(
            padding: EdgeInsets.only(top: 6, left: 4),
            child: Text(
              'Format JPG, PNG, atau WebP. Maksimal 3 foto, masing-masing 5 MB.',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.inkMuted,
                height: 1.35,
              ),
            ),
          ),
      ],
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    required this.badge,
    required this.caption,
    required this.image,
    required this.onRemove,
  });

  final String badge;
  final String caption;
  final Widget image;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 228,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            image,
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[
                    Color(0x66000000),
                    Color(0x00000000),
                    Color(0x73000000),
                  ],
                  stops: <double>[0.0, 0.45, 1.0],
                ),
              ),
            ),
            Positioned(top: 10, left: 10, child: _PhotoBadge(label: badge)),
            Positioned(
              top: 6,
              right: 6,
              child: Material(
                color: const Color(0x99000000),
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onRemove,
                  child: const Padding(
                    padding: EdgeInsets.all(6),
                    child: Icon(
                      Icons.close_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 12,
              right: 12,
              bottom: 10,
              child: Text(
                caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddPhotoTile extends StatelessWidget {
  const _AddPhotoTile({required this.isLoading, required this.onTap});

  final bool isLoading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 132,
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: isLoading ? null : onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: AppColors.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: isLoading
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: CircularProgressIndicator(strokeWidth: 2.4),
                      )
                    : const Icon(
                        Icons.add_a_photo_outlined,
                        color: AppColors.heritageGreen,
                        size: 22,
                      ),
              ),
              const SizedBox(height: 10),
              Text(
                isLoading ? 'Memproses...' : 'Tambah Foto',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              const Text(
                'dari galeri',
                style: TextStyle(fontSize: 12, color: AppColors.inkMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyPhotoSlot extends StatelessWidget {
  const _EmptyPhotoSlot({required this.isLoading, required this.onTap});

  final bool isLoading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: isLoading ? null : onTap,
        child: SizedBox(
          height: 176,
          width: double.infinity,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(
                  color: AppColors.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: isLoading
                    ? const Padding(
                        padding: EdgeInsets.all(14),
                        child: CircularProgressIndicator(strokeWidth: 2.4),
                      )
                    : const Icon(
                        Icons.add_a_photo_outlined,
                        color: AppColors.heritageGreen,
                        size: 24,
                      ),
              ),
              const SizedBox(height: 12),
              Text(
                isLoading ? 'Memproses foto...' : 'Tambah Foto',
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              const Text(
                'Pilih 1–3 foto dari galeri',
                style: TextStyle(fontSize: 12.5, color: AppColors.inkMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PhotoBadge extends StatelessWidget {
  const _PhotoBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0x99000000),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.step,
    required this.title,
    required this.subtitle,
  });

  final String step;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.heritageGreen,
            shape: BoxShape.circle,
          ),
          child: Text(
            step,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.inkMuted,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.inkMuted,
        ),
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message});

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
