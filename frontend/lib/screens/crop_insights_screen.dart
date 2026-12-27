import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/providers/app_state_provider.dart';
import '../core/theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'crop_details_screen.dart';

class CropInsightsScreen extends StatefulWidget {
  const CropInsightsScreen({super.key});

  @override
  State<CropInsightsScreen> createState() => _CropInsightsScreenState();
}

class _CropInsightsScreenState extends State<CropInsightsScreen> {
  final _searchCtrl = TextEditingController();
  String _category = 'all';
  List<Map<String, dynamic>> _crops = [];
  bool _fromCache = false;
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
    bool cached = false;

    if (state.isOnline) {
      try {
        final resp = await state.api.get('/api/crops', query: {'lang': state.language});
        items = ((resp['items'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        await state.cache.cacheCrops(items);
      } catch (_) {
        cached = true;
      }
    } else {
      cached = true;
    }

    if (items.isEmpty) {
      items = ((state.cache.offlineBundle['crops'] as List?) ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      cached = true;
    }

    if (mounted) {
      setState(() {
        _crops = items;
        _fromCache = cached;
        _loading = false;
      });
    }
  }

  String _loc(Map<String, dynamic> c, String field, String lang) {
    return (c['${field}_$lang'] ?? c[field] ?? c['${field}_en'] ?? '').toString();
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

    final categories = ['all', 'cereal', 'oilseed', 'commercial', 'fiber', 'vegetable', 'fruit', 'plantation'];
    final filtered = _crops.where((c) {
      if (_category != 'all' && c['category'] != _category) return false;
      if (query.isEmpty) return true;
      return '${c['name_en']} ${c['name_ta']} ${c['name_hi']} ${c['slug']}'
          .toLowerCase()
          .contains(query);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  StatusBadge(
                    label: _fromCache ? 'Offline Bundle' : 'Synced Database',
                    icon: _fromCache ? Icons.offline_pin_rounded : Icons.cloud_done_rounded,
                    backgroundColor: _fromCache ? AppTheme.softAmber : AppTheme.softMint,
                    foregroundColor: _fromCache ? AppTheme.harvestGold : AppTheme.primaryGreen,
                  ),
                  const Spacer(),
                  Text(
                    '${filtered.length} crops',
                    style: const TextStyle(color: AppTheme.textSecondary, fontWeight: FontWeight.w600),
                  ),
                ],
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
              SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: categories.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (ctx, i) {
                    final cat = categories[i];
                    final selected = _category == cat;
                    return ChoiceChip(
                      label: Text(cat[0].toUpperCase() + cat.substring(1)),
                      selected: selected,
                      labelStyle: TextStyle(
                        color: selected ? Colors.white : AppTheme.primaryGreen,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) => setState(() => _category = cat),
                    );
                  },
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
                  child: LayoutBuilder(
                    builder: (ctx, constraints) {
                      final cols = constraints.maxWidth > 720 ? 3 : 2;
                      return GridView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: filtered.length,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: cols,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.08,
                        ),
                        itemBuilder: (cCtx, i) {
                          final crop = filtered[i];
                          final slug = (crop['slug'] ?? '').toString();
                          return Card(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => CropDetailsScreen(cropSlug: slug, initialCrop: crop),
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        CircleAvatar(
                                          backgroundColor: AppTheme.softMint,
                                          child: Icon(
                                            cropIconData(crop['icon_key']?.toString() ?? slug),
                                            color: AppTheme.primaryGreen,
                                          ),
                                        ),
                                        const Spacer(),
                                        StatusBadge(
                                          label: (crop['water_requirement'] ?? '').toString(),
                                          icon: Icons.water_drop_outlined,
                                          backgroundColor: AppTheme.softSky,
                                          foregroundColor: AppTheme.skyBlue,
                                        ),
                                      ],
                                    ),
                                    const Spacer(),
                                    Text(
                                      _loc(crop, 'name', state.language),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15.5,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      (crop['duration_days'] ?? '').toString(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      _loc(crop, 'soil', state.language),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppTheme.textSecondary,
                                        height: 1.25,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}
