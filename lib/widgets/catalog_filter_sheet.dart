import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/app_theme.dart';
import '../models/catalog_query.dart';
import '../models/vehicle_enums.dart';

/// Membuka bottom sheet filter katalog. Mengembalikan query baru (kata kunci
/// & urutan dipertahankan) bila pengguna menekan "Terapkan Filter", atau
/// `null` bila sheet ditutup.
Future<CatalogQuery?> showCatalogFilterSheet(
  BuildContext context,
  CatalogQuery initial,
) {
  return showModalBottomSheet<CatalogQuery>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _CatalogFilterSheet(initial: initial),
  );
}

/// Membuka bottom sheet pilihan urutan katalog.
Future<CatalogSort?> showCatalogSortSheet(
  BuildContext context,
  CatalogSort current,
) {
  return showModalBottomSheet<CatalogSort>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const _SheetHeader(title: 'Urutkan Katalog'),
              for (final option in CatalogSort.values)
                ListTile(
                  onTap: () => Navigator.of(sheetContext).pop(option),
                  leading: Icon(
                    option == current
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    color: option == current
                        ? AppColors.heritageGreen
                        : AppColors.outline,
                  ),
                  title: Text(
                    option.label,
                    style: TextStyle(
                      fontWeight: option == current
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: AppColors.ink,
                    ),
                  ),
                  trailing: option == current
                      ? const Icon(
                          Icons.check_rounded,
                          color: AppColors.heritageGreen,
                        )
                      : null,
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      );
    },
  );
}

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 8, 6),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.2),
            ),
          ),
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            tooltip: 'Tutup',
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
    );
  }
}

class _CatalogFilterSheet extends StatefulWidget {
  const _CatalogFilterSheet({required this.initial});

  final CatalogQuery initial;

  @override
  State<_CatalogFilterSheet> createState() => _CatalogFilterSheetState();
}

class _CatalogFilterSheetState extends State<_CatalogFilterSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _minPriceController;
  late final TextEditingController _maxPriceController;
  late final TextEditingController _minYearController;
  late final TextEditingController _maxYearController;

  VehicleCategory? _category;
  ListingStatus? _status;
  VehicleCondition? _condition;
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _category = initial.category;
    _status = initial.status;
    _condition = initial.condition;
    _minPriceController = TextEditingController(
      text: initial.minPrice?.toString() ?? '',
    );
    _maxPriceController = TextEditingController(
      text: initial.maxPrice?.toString() ?? '',
    );
    _minYearController = TextEditingController(
      text: initial.minYear?.toString() ?? '',
    );
    _maxYearController = TextEditingController(
      text: initial.maxYear?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _minPriceController.dispose();
    _maxPriceController.dispose();
    _minYearController.dispose();
    _maxYearController.dispose();
    super.dispose();
  }

  int? _parse(String text) {
    final trimmed = text.trim();
    return trimmed.isEmpty ? null : int.tryParse(trimmed);
  }

  String? _rangeError({
    required String minText,
    required String maxText,
    required String label,
  }) {
    final min = _parse(minText);
    final max = _parse(maxText);
    if (min != null && max != null && min > max) {
      return '$label minimum tidak boleh melebihi $label maksimum.';
    }
    return null;
  }

  String? _validatePrice(String? value, {required bool isMin}) {
    final text = value?.trim() ?? '';
    if (text.isNotEmpty) {
      final parsed = int.tryParse(text);
      if (parsed == null || parsed <= 0) return 'Harga harus lebih dari 0.';
      if (parsed > 999999999999) return 'Harga terlalu besar.';
    }
    if (isMin) {
      return _rangeError(
        minText: _minPriceController.text,
        maxText: _maxPriceController.text,
        label: 'Harga',
      );
    }
    return null;
  }

  String? _validateYear(String? value, {required bool isMin}) {
    final text = value?.trim() ?? '';
    if (text.isNotEmpty) {
      final parsed = int.tryParse(text);
      final maxYear = DateTime.now().year;
      if (parsed == null || parsed < 1900 || parsed > maxYear) {
        return 'Tahun harus antara 1900 dan $maxYear.';
      }
    }
    if (isMin) {
      return _rangeError(
        minText: _minYearController.text,
        maxText: _maxYearController.text,
        label: 'Tahun',
      );
    }
    return null;
  }

  void _reset() {
    // Kembalikan dulu nilai awal FormField (controller dikembalikan ke nilai
    // lama oleh reset), lalu kosongkan controller agar benar-benar bersih.
    _formKey.currentState?.reset();
    _minPriceController.clear();
    _maxPriceController.clear();
    _minYearController.clear();
    _maxYearController.clear();
    setState(() {
      _category = null;
      _status = null;
      _condition = null;
      _autovalidateMode = AutovalidateMode.disabled;
    });
  }

  void _apply() {
    FocusScope.of(context).unfocus();
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) {
      setState(() => _autovalidateMode = AutovalidateMode.onUserInteraction);
      return;
    }

    final next = widget.initial.copyWith(
      category: _category,
      status: _status,
      condition: _condition,
      minPrice: _parse(_minPriceController.text),
      maxPrice: _parse(_maxPriceController.text),
      minYear: _parse(_minYearController.text),
      maxYear: _parse(_maxYearController.text),
    );
    Navigator.of(context).pop(next);
  }

  Widget _choiceChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      selectedColor: AppColors.primaryContainer,
      backgroundColor: Colors.white,
      side: BorderSide(
        color: selected ? AppColors.heritageGreen : AppColors.outlineVariant,
      ),
      labelStyle: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: selected ? AppColors.onPrimaryContainer : AppColors.inkMuted,
      ),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.viewInsetsOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.9;

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsets),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const _SheetHeader(title: 'Filter Katalog'),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Form(
                  key: _formKey,
                  autovalidateMode: _autovalidateMode,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const _FilterSectionLabel('Kategori'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          _choiceChip(
                            label: 'Semua',
                            selected: _category == null,
                            onTap: () => setState(() => _category = null),
                          ),
                          for (final category in VehicleCategory.values)
                            _choiceChip(
                              label: category.label,
                              selected: _category == category,
                              onTap: () => setState(() => _category = category),
                            ),
                        ],
                      ),
                      const _FilterSectionLabel('Status Iklan'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          _choiceChip(
                            label: 'Semua',
                            selected: _status == null,
                            onTap: () => setState(() => _status = null),
                          ),
                          for (final status in ListingStatus.values)
                            _choiceChip(
                              label: status.label,
                              selected: _status == status,
                              onTap: () => setState(() => _status = status),
                            ),
                        ],
                      ),
                      const _FilterSectionLabel('Kondisi Kendaraan'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          _choiceChip(
                            label: 'Semua',
                            selected: _condition == null,
                            onTap: () => setState(() => _condition = null),
                          ),
                          for (final condition in VehicleCondition.values)
                            _choiceChip(
                              label: condition.label,
                              selected: _condition == condition,
                              onTap: () =>
                                  setState(() => _condition = condition),
                            ),
                        ],
                      ),
                      const _FilterSectionLabel('Rentang Harga (Rp)'),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(
                            child: TextFormField(
                              controller: _minPriceController,
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.next,
                              inputFormatters: <TextInputFormatter>[
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(12),
                              ],
                              decoration: const InputDecoration(
                                labelText: 'Harga minimum',
                                hintText: 'mis. 50000000',
                                isDense: true,
                              ),
                              validator: (value) =>
                                  _validatePrice(value, isMin: true),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _maxPriceController,
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.next,
                              inputFormatters: <TextInputFormatter>[
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(12),
                              ],
                              decoration: const InputDecoration(
                                labelText: 'Harga maksimum',
                                hintText: 'mis. 250000000',
                                isDense: true,
                              ),
                              validator: (value) =>
                                  _validatePrice(value, isMin: false),
                            ),
                          ),
                        ],
                      ),
                      const _FilterSectionLabel('Rentang Tahun'),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(
                            child: TextFormField(
                              controller: _minYearController,
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.next,
                              inputFormatters: <TextInputFormatter>[
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(4),
                              ],
                              decoration: const InputDecoration(
                                labelText: 'Tahun minimum',
                                hintText: 'mis. 1970',
                                isDense: true,
                              ),
                              validator: (value) =>
                                  _validateYear(value, isMin: true),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _maxYearController,
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.done,
                              inputFormatters: <TextInputFormatter>[
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(4),
                              ],
                              decoration: const InputDecoration(
                                labelText: 'Tahun maksimum',
                                hintText: 'mis. 1995',
                                isDense: true,
                              ),
                              validator: (value) =>
                                  _validateYear(value, isMin: false),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(
                  top: BorderSide(color: AppColors.outlineVariant),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _reset,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                        child: const Text('Reset'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: FilledButton.icon(
                        onPressed: _apply,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        icon: const Icon(Icons.check_rounded, size: 20),
                        label: const Text('Terapkan Filter'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterSectionLabel extends StatelessWidget {
  const _FilterSectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 10),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
      ),
    );
  }
}
