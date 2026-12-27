import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/providers/app_state_provider.dart';
import '../core/theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'disease_guidance_screen.dart';
import 'fertilizer_guide_screen.dart';

class CropDetailsScreen extends StatefulWidget {
  final String cropSlug;
  final Map<String, dynamic>? initialCrop;

  const CropDetailsScreen({super.key, required this.cropSlug, this.initialCrop});

  @override
  State<CropDetailsScreen> createState() => _CropDetailsScreenState();
}

class _CropDetailsScreenState extends State<CropDetailsScreen> {
  Map<String, dynamic>? _crop;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _crop = widget.initialCrop;
    _load();
  }

  Future<void> _load() async {
    final state = context.read<AppStateProvider>();
    Map<String, dynamic>? found;
    if (state.isOnline) {
      try {
        final resp = await state.api.get(
          '/api/crops/${widget.cropSlug}',
          query: {'lang': state.language},
        );
        found = resp['crop'] as Map<String, dynamic>?;
      } catch (_) {}
    }
    if (found == null) {
      final list = ((state.cache.offlineBundle['crops'] as List?) ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e));
      for (final c in list) {
        if (c['slug'] == widget.cropSlug) {
          found = c;
          break;
        }
      }
    }
    if (mounted) {
      setState(() {
        _crop = found ?? _crop;
        _loading = false;
      });
    }
  }

  String _loc(String field, String lang) {
    final c = _crop;
    if (c == null) return '';
    if (c['translations'] is Map) {
      final tr = (c['translations'] as Map)[lang];
      if (tr is Map && tr[field] != null) return tr[field].toString();
    }
    return (c['${field}_$lang'] ?? c[field] ?? c['${field}_en'] ?? '').toString();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppStateProvider>();
    final l10n = state.l10n;
    final lang = state.language;

    if (_loading && _crop == null) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.cropSlug)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_crop == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Crop Details')),
        body: const Center(child: Text('Crop details not found.')),
      );
    }

    final sections = [
      (l10n.t('season'), _loc('season', lang), Icons.calendar_month_rounded, AppTheme.harvestGold),
      (l10n.t('soil'), _loc('soil', lang), Icons.terrain_rounded, const Color(0xFF6D4C41)),
      (l10n.t('irrigation'), _loc('irrigation', lang), Icons.water_drop_rounded, AppTheme.skyBlue),
      (l10n.t('fertilizer_schedule'), _loc('fertilizer_schedule', lang), Icons.science_rounded, const Color(0xFF6A1B9A)),
      (l10n.t('common_diseases'), _loc('diseases', lang), Icons.coronavirus_outlined, AppTheme.dangerRed),
      (l10n.t('pest_prevention'), _loc('pest_prevention', lang), Icons.shield_outlined, AppTheme.primaryGreen),
      (l10n.t('harvesting'), _loc('harvesting', lang), Icons.agriculture_rounded, const Color(0xFF00796B)),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(_loc('name', lang))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppTheme.heroGradient,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: Colors.white,
                  child: Icon(
                    cropIconData(_crop!['icon_key']?.toString() ?? widget.cropSlug),
                    size: 32,
                    color: AppTheme.primaryGreen,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _loc('name', lang),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          StatusBadge(
                            label: '${_crop!['duration_days'] ?? ''}',
                            icon: Icons.schedule_rounded,
                            backgroundColor: Colors.white.withValues(alpha: 0.2),
                            foregroundColor: Colors.white,
                          ),
                          StatusBadge(
                            label: '${_crop!['water_requirement'] ?? ''} water',
                            icon: Icons.water_drop_outlined,
                            backgroundColor: Colors.white.withValues(alpha: 0.2),
                            foregroundColor: Colors.white,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => FertilizerGuideScreen(initialCrop: widget.cropSlug),
                    ),
                  ),
                  icon: const Icon(Icons.science_outlined, size: 18),
                  label: Text(l10n.t('fertilizer')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => DiseaseGuidanceScreen(initialCrop: widget.cropSlug),
                    ),
                  ),
                  icon: const Icon(Icons.healing_outlined, size: 18),
                  label: Text(l10n.t('diseases')),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ...sections.map(
            (s) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(s.$3, color: s.$4, size: 22),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              s.$1,
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        s.$2,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.48,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
