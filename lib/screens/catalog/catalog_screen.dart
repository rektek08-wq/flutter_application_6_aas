import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/app_theme.dart';
import '../../models/vehicle.dart';
import '../../providers/catalog_provider.dart';
import '../../providers/favorites_provider.dart';
import '../../widgets/catalog_filter_sheet.dart';
import '../../widgets/state_views.dart';
import '../../widgets/vehicle_card.dart';
import '../favorites/favorite_flow.dart';
import '../listing/listing_flow.dart';
import '../vehicle/vehicle_detail_screen.dart';

/// Katalog publik: pencarian, filter, urutan, favorit, dan pull-to-refresh.
class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<CatalogProvider>().load();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _onRefresh() async {
    final provider = context.read<CatalogProvider>();
    await provider.refresh();
    if (!mounted) return;

    final error = provider.errorMessage;
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat ulang katalog. $error')),
      );
    }
  }

  void _openDetail(Vehicle vehicle) {
    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => VehicleDetailScreen(vehicleId: vehicle.id),
      ),
    );
  }

  Future<void> _openFilterSheet() async {
    final catalog = context.read<CatalogProvider>();
    final result = await showCatalogFilterSheet(context, catalog.query);
    if (!mounted || result == null) return;
    catalog.applyQuery(result);
  }

  Future<void> _openSortSheet() async {
    final catalog = context.read<CatalogProvider>();
    final selected = await showCatalogSortSheet(context, catalog.query.sort);
    if (!mounted || selected == null) return;
    catalog.setSort(selected);
  }

  void _resetAll() {
    _searchController.clear();
    context.read<CatalogProvider>().resetAll();
  }

  void _clearSearch() {
    _searchController.clear();
    context.read<CatalogProvider>().clearKeyword();
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogProvider>();
    final favorites = context.watch<FavoritesProvider>();

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: <Widget>[
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.heritageGreen,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.garage_rounded,
                color: Colors.white,
                size: 21,
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: const <Widget>[
                Text(
                  'Klasik',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    color: AppColors.ink,
                  ),
                ),
                Text(
                  'Mobil & motor klasik',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.brass,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: <Widget>[
          _buildControls(catalog),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _onRefresh,
              color: AppColors.heritageGreen,
              child: _buildBody(catalog, favorites),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControls(CatalogProvider catalog) {
    final query = catalog.query;
    final filterCount = query.activeFilterCount;
    final showClear =
        query.keyword.isNotEmpty || _searchController.text.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onChanged: catalog.setKeyword,
            onSubmitted: (_) => catalog.submitSearch(),
            decoration: InputDecoration(
              hintText: 'Cari judul, kota, atau deskripsi...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: showClear
                  ? IconButton(
                      onPressed: _clearSearch,
                      tooltip: 'Hapus pencarian',
                      icon: const Icon(Icons.close_rounded),
                    )
                  : null,
              isDense: true,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: _CatalogControlButton(
                  icon: Icons.tune_rounded,
                  label: filterCount > 0 ? 'Filter ($filterCount)' : 'Filter',
                  highlighted: filterCount > 0,
                  onPressed: _openFilterSheet,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _CatalogControlButton(
                  icon: Icons.swap_vert_rounded,
                  label: query.sort.label,
                  onPressed: _openSortSheet,
                ),
              ),
            ],
          ),
          if (filterCount > 0) ...<Widget>[
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: <Widget>[
                  if (query.category != null)
                    _ActiveFilterChip(
                      label: query.category!.label,
                      onRemove: () =>
                          catalog.applyQuery(query.copyWith(category: null)),
                    ),
                  if (query.status != null)
                    _ActiveFilterChip(
                      label: 'Status: ${query.status!.label}',
                      onRemove: () =>
                          catalog.applyQuery(query.copyWith(status: null)),
                    ),
                  if (query.condition != null)
                    _ActiveFilterChip(
                      label: 'Kondisi: ${query.condition!.label}',
                      onRemove: () =>
                          catalog.applyQuery(query.copyWith(condition: null)),
                    ),
                  if (query.minPrice != null || query.maxPrice != null)
                    _ActiveFilterChip(
                      label: query.priceRangeLabel,
                      onRemove: () => catalog.applyQuery(
                        query.copyWith(minPrice: null, maxPrice: null),
                      ),
                    ),
                  if (query.minYear != null || query.maxYear != null)
                    _ActiveFilterChip(
                      label: query.yearRangeLabel,
                      onRemove: () => catalog.applyQuery(
                        query.copyWith(minYear: null, maxYear: null),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.only(left: 2),
                    child: TextButton(
                      onPressed: catalog.clearFilters,
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        minimumSize: const Size(0, 32),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        textStyle: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      child: const Text('Hapus filter'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBody(CatalogProvider catalog, FavoritesProvider favorites) {
    if (catalog.vehicles.isNotEmpty) {
      return _buildList(catalog, favorites);
    }
    if (catalog.errorMessage != null && !catalog.isLoading) {
      return ErrorView(
        title: 'Gagal memuat katalog',
        message: catalog.errorMessage!,
        onRetry: () => context.read<CatalogProvider>().refresh(),
      );
    }
    if (catalog.isLoading || !catalog.hasLoadedOnce) {
      return _buildSkeleton();
    }
    if (catalog.query.hasConstraints) {
      return EmptyView(
        icon: Icons.search_off_rounded,
        title: 'Kendaraan tidak ditemukan',
        message:
            'Coba kata kunci lain atau longgarkan filter pencarianmu, '
            'lalu cari kembali.',
        actionLabel: 'Reset Pencarian',
        actionIcon: Icons.restart_alt_rounded,
        onAction: _resetAll,
      );
    }
    return EmptyView(
      icon: Icons.directions_car_outlined,
      title: 'Belum ada kendaraan klasik',
      message:
          'Jadilah yang pertama memasang iklan mobil atau motor klasikmu '
          'di Klasik.',
      actionLabel: 'Pasang Iklan',
      onAction: () => startCreateListingFlow(context),
    );
  }

  Widget _buildSkeleton() {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 104),
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: 3,
      separatorBuilder: (context, index) => const SizedBox(height: 16),
      itemBuilder: (context, index) => const VehicleCardSkeleton(),
    );
  }

  Widget _buildList(CatalogProvider catalog, FavoritesProvider favorites) {
    final vehicles = catalog.vehicles;
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 104),
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: vehicles.length + 1,
      separatorBuilder: (context, index) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _CatalogHeader(count: vehicles.length),
              if (catalog.isLoading)
                const Padding(
                  padding: EdgeInsets.only(top: 10),
                  child: ClipRRect(
                    borderRadius: BorderRadius.all(Radius.circular(2)),
                    child: LinearProgressIndicator(minHeight: 3),
                  ),
                ),
            ],
          );
        }
        final vehicle = vehicles[index - 1];
        return VehicleCard(
          vehicle: vehicle,
          isFavorite: favorites.isFavorite(vehicle.id),
          onTap: () => _openDetail(vehicle),
          onFavoriteTap: () => toggleFavoriteFlow(context, vehicle),
        );
      },
    );
  }
}

class _CatalogControlButton extends StatelessWidget {
  const _CatalogControlButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.highlighted = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 46),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        backgroundColor: highlighted
            ? AppColors.primaryContainer
            : AppColors.surface,
        foregroundColor: highlighted
            ? AppColors.onPrimaryContainer
            : AppColors.heritageGreen,
        side: BorderSide(
          color: highlighted
              ? AppColors.heritageGreen
              : AppColors.outlineVariant,
        ),
        textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

class _ActiveFilterChip extends StatelessWidget {
  const _ActiveFilterChip({required this.label, required this.onRemove});

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: InputChip(
        label: Text(label),
        onDeleted: onRemove,
        onPressed: onRemove,
        deleteButtonTooltipMessage: 'Hapus filter',
        backgroundColor: AppColors.primaryContainer,
        deleteIconColor: AppColors.heritageGreen,
        side: BorderSide.none,
        visualDensity: VisualDensity.compact,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        labelStyle: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: AppColors.onPrimaryContainer,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 4),
      ),
    );
  }
}

class _CatalogHeader extends StatelessWidget {
  const _CatalogHeader({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Koleksi Klasik',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  count == 1
                      ? '1 kendaraan ditemukan'
                      : '$count kendaraan ditemukan',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.inkMuted,
                    fontWeight: FontWeight.w500,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 36,
            height: 3,
            decoration: BoxDecoration(
              color: AppColors.brass,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }
}
