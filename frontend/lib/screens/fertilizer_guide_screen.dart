import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/config/app_config.dart';
import '../core/providers/app_state_provider.dart';
import '../core/theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class FertilizerGuideScreen extends StatefulWidget {
  final String? initialCrop;
  const FertilizerGuideScreen({super.key, this.initialCrop});

  @override
  State<FertilizerGuideScreen> createState() => _FertilizerGuideScreenState();
}

class _FertilizerGuideScreenState extends State<FertilizerGuideScreen> {
  final _locationCtrl = TextEditingController();
  String _crop = 'paddy';
  String _soilType = 'loamy';
  String _soilCondition = 'normal';
  String _growthStage = 'basal';

  Map<String, dynamic>? _result;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppStateProvider>();
    _crop = widget.initialCrop ?? state.currentUser?.primaryCrop ?? 'paddy';
    _locationCtrl.text = state.currentUser?.district ?? 'Thanjavur';
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchGuidance());
  }

  Future<void> _fetchGuidance() async {
    final state = context.read<AppStateProvider>();
    setState(() => _loading = true);
    Map<String, dynamic>? rec;

    if (state.isOnline) {
      try {
        final resp = await state.api.post('/api/fertilizer/recommend', body: {
          'crop': _crop,
          'soil_type': _soilType,
          'soil_condition': _soilCondition,
          'growth_stage': _growthStage,
          'location': _locationCtrl.text.trim(),
          'language': state.language,
        });
        rec = resp['recommendation'] as Map<String, dynamic>?;
      } catch (_) {}
    }

    if (rec == null) {
      final lang = state.language;
      final guides = ((state.cache.offlineBundle['fertilizer_guides'] as List?) ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      final match = guides.cast<Map<String, dynamic>?>().firstWhere(
            (g) => g?['crop_slug'] == _crop && g?['growth_stage'] == _growthStage,
            orElse: () => guides.cast<Map<String, dynamic>?>().firstWhere(
                  (g) => g?['crop_slug'] == _crop,
                  orElse: () => null,
                ),
          );
      if (match != null) {
        rec = {
          'crop_name': AppConfig.cropName(_crop, lang),
          'growth_stage': match['growth_stage'],
          'guidance': match['guidance_$lang'] ?? match['guidance_en'],
          'nutrients_info': match['nutrients_info_$lang'] ?? match['nutrients_info_en'],
          'application_timing':
              match['application_timing_$lang'] ?? match['application_timing_en'],
          'precautions': match['precautions_$lang'] ?? match['precautions_en'],
          'organic_alternatives':
              match['organic_alternatives_$lang'] ?? match['organic_alternatives_en'],
          'lab_disclaimer': match['lab_disclaimer_$lang'] ?? match['lab_disclaimer_en'],
        };
      }
    }

    if (mounted) {
      setState(() {
        _result = rec;
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    _locationCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppStateProvider>();
    final l10n = state.l10n;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.t('fertilizer'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          NoticeBanner(
            title: l10n.t('lab_disclaimer_title'),
            message: _result?['lab_disclaimer']?.toString() ??
                'General educational guidance only. Exact fertilizer doses require a laboratory Soil Health Card test.',
            icon: Icons.science_outlined,
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: _crop,
                    decoration: const InputDecoration(labelText: 'Crop'),
                    items: AppConfig.supportedCrops
                        .map((slug) => DropdownMenuItem(
                              value: slug,
                              child: Text(AppConfig.cropName(slug, state.language)),
                            ))
                        .toList(),
                    onChanged: (v) => setState(() => _crop = v ?? 'paddy'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _soilType,
                          decoration: const InputDecoration(labelText: 'Soil Type'),
                          items: const ['loamy', 'clay', 'sandy', 'red', 'black', 'alluvial']
                              .map((s) => DropdownMenuItem(
                                    value: s,
                                    child: Text(s[0].toUpperCase() + s.substring(1)),
                                  ))
                              .toList(),
                          onChanged: (v) => setState(() => _soilType = v ?? 'loamy'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _growthStage,
                          decoration: const InputDecoration(labelText: 'Growth Stage'),
                          items: const [
                            DropdownMenuItem(value: 'basal', child: Text('Basal / Planting')),
                            DropdownMenuItem(value: 'vegetative', child: Text('Vegetative')),
                            DropdownMenuItem(value: 'flowering', child: Text('Flowering / Pod')),
                          ],
                          onChanged: (v) => setState(() => _growthStage = v ?? 'basal'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _soilCondition,
                    decoration: const InputDecoration(labelText: 'Soil Condition'),
                    items: const [
                      DropdownMenuItem(value: 'normal', child: Text('Normal')),
                      DropdownMenuItem(value: 'acidic', child: Text('Acidic')),
                      DropdownMenuItem(value: 'alkaline', child: Text('Alkaline / Sodic')),
                      DropdownMenuItem(value: 'saline', child: Text('Saline')),
                      DropdownMenuItem(value: 'low_organic', child: Text('Low Organic Matter')),
                      DropdownMenuItem(value: 'waterlogged', child: Text('Waterlogged')),
                    ],
                    onChanged: (v) => setState(() => _soilCondition = v ?? 'normal'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _locationCtrl,
                    decoration: InputDecoration(
                      labelText: l10n.t('district'),
                      prefixIcon: const Icon(Icons.location_on_outlined),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _loading ? null : _fetchGuidance,
                    icon: const Icon(Icons.auto_awesome_outlined),
                    label: Text(l10n.t('get_guidance')),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          if (_loading)
            const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
          else if (_result != null) ...[
            _InfoCard(
              title: 'General Guidance (${_result!['crop_name'] ?? _crop})',
              body: _result!['guidance']?.toString() ?? '',
              icon: Icons.eco_rounded,
              color: AppTheme.primaryGreen,
            ),
            if ((_result!['soil_condition_note'] ?? '').toString().isNotEmpty)
              _InfoCard(
                title: 'Soil Condition Note',
                body: _result!['soil_condition_note'].toString(),
                icon: Icons.terrain_rounded,
                color: AppTheme.harvestGold,
              ),
            _InfoCard(
              title: 'Key Nutrient Roles',
              body: _result!['nutrients_info']?.toString() ?? '',
              icon: Icons.biotech_rounded,
              color: AppTheme.skyBlue,
            ),
            _InfoCard(
              title: 'Application Timing',
              body: _result!['application_timing']?.toString() ?? '',
              icon: Icons.schedule_rounded,
              color: const Color(0xFF00796B),
            ),
            _InfoCard(
              title: 'Organic Alternatives',
              body: _result!['organic_alternatives']?.toString() ?? '',
              icon: Icons.compost_rounded,
              color: const Color(0xFF2E7D32),
            ),
            _InfoCard(
              title: 'Precautions',
              body: _result!['precautions']?.toString() ?? '',
              icon: Icons.warning_amber_rounded,
              color: AppTheme.dangerRed,
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String title;
  final String body;
  final IconData icon;
  final Color color;

  const _InfoCard({
    required this.title,
    required this.body,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    if (body.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: color, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(body, style: const TextStyle(fontSize: 14, height: 1.45)),
            ],
          ),
        ),
      ),
    );
  }
}
