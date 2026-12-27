import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/config/app_config.dart';
import '../core/providers/app_state_provider.dart';
import '../core/theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class MarketplaceScreen extends StatefulWidget {
  const MarketplaceScreen({super.key});

  @override
  State<MarketplaceScreen> createState() => _MarketplaceScreenState();
}

class _MarketplaceScreenState extends State<MarketplaceScreen> {
  final _searchCtrl = TextEditingController();
  String _selectedCrop = 'all';
  String _selectedDistrict = 'all';
  List<Map<String, dynamic>> _prices = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final state = context.read<AppStateProvider>();
    setState(() => _loading = true);
    List<Map<String, dynamic>> items = [];

    if (state.isOnline) {
      try {
        final resp = await state.api.get('/api/marketplace/prices', query: {'lang': state.language});
        items = ((resp['items'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        await state.cache.cacheMarket(items);
      } catch (_) {}
    }

    if (items.isEmpty) {
      final lang = state.language;
      items = ((state.cache.offlineBundle['market_prices'] as List?) ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .map((p) => {
                ...p,
                'crop_name': p['crop_name_$lang'] ?? p['crop_name_en'],
              })
          .toList();
    }

    if (mounted) {
      setState(() {
        _prices = items;
        _loading = false;
      });
    }
  }

  void _showComparisonSheet() {
    final state = context.read<AppStateProvider>();
    final cropToCompare = _selectedCrop == 'all'
        ? (state.currentUser?.primaryCrop ?? 'paddy')
        : _selectedCrop;
    final rows = _prices.where((p) => p['crop_slug'] == cropToCompare).toList()
      ..sort((a, b) =>
          ((b['price_per_quintal'] as num?) ?? 0).compareTo((a['price_per_quintal'] as num?) ?? 0));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final maxP = rows.isNotEmpty ? (rows.first['price_per_quintal'] as num).toDouble() : 1.0;
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Market Comparison — ${AppConfig.cropName(cropToCompare, state.language)}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const StatusBadge(
                label: 'Demonstration Sample Data (Not Live Mandi Feed)',
                icon: Icons.info_outline_rounded,
                backgroundColor: AppTheme.softAmber,
                foregroundColor: AppTheme.harvestGold,
              ),
              const SizedBox(height: 16),
              if (rows.isEmpty)
                const Text('No comparison data found for this crop.')
              else
                ...rows.map((r) {
                  final price = (r['price_per_quintal'] as num).toDouble();
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                '${r['market_name']} (${r['district']})',
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                            Text(
                              '₹${price.toStringAsFixed(0)}/qtl',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppTheme.primaryGreen,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        LinearProgressIndicator(
                          value: (price / maxP).clamp(0.0, 1.0),
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(8),
                          backgroundColor: AppTheme.softMint,
                          color: AppTheme.primaryGreen,
                        ),
                      ],
                    ),
                  );
                }),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppStateProvider>();
    final l10n = state.l10n;
    final query = _searchCtrl.text.trim().toLowerCase();

    final districts = ['all', ..._prices.map((p) => (p['district'] ?? '').toString()).toSet().toList()..sort()];
    final filtered = _prices.where((p) {
      if (_selectedCrop != 'all' && p['crop_slug'] != _selectedCrop) return false;
      if (_selectedDistrict != 'all' && p['district'] != _selectedDistrict) return false;
      if (query.isEmpty) return true;
      return '${p['crop_name']} ${p['market_name']} ${p['district']}'.toLowerCase().contains(query);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            children: [
              NoticeBanner(
                title: l10n.t('demo_data_badge'),
                message: l10n.t('demo_data_notice'),
                icon: Icons.info_outline_rounded,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _searchCtrl,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: l10n.t('search'),
                  prefixIcon: const Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedCrop,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Crop',
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      items: [
                        const DropdownMenuItem(value: 'all', child: Text('All Crops')),
                        ...AppConfig.supportedCrops.map((slug) => DropdownMenuItem(
                              value: slug,
                              child: Text(AppConfig.cropName(slug, state.language)),
                            )),
                      ],
                      onChanged: (v) => setState(() => _selectedCrop = v ?? 'all'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: districts.contains(_selectedDistrict) ? _selectedDistrict : 'all',
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'District',
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      items: districts
                          .map((d) => DropdownMenuItem(
                                value: d,
                                child: Text(d == 'all' ? 'All Districts' : d),
                              ))
                          .toList(),
                      onChanged: (v) => setState(() => _selectedDistrict = v ?? 'all'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _prices.isEmpty ? null : _showComparisonSheet,
                  icon: const Icon(Icons.compare_arrows_rounded),
                  label: Text(l10n.t('compare_markets')),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                    itemCount: filtered.length,
                    itemBuilder: (ctx, i) {
                      final p = filtered[i];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: AppTheme.softMint,
                              child: Icon(
                                cropIconData((p['crop_slug'] ?? '').toString()),
                                color: AppTheme.primaryGreen,
                              ),
                            ),
                            title: Text(
                              '${p['crop_name'] ?? p['crop_name_en']} — ${p['market_name']}',
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                            ),
                            subtitle: Text(
                              '${p['district']}, ${p['state']} • Updated: ${p['updated_date']}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '₹${p['price_per_kg']}/kg',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.primaryGreen,
                                    fontSize: 15,
                                  ),
                                ),
                                Text(
                                  '₹${p['price_per_quintal']}/qtl',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}
