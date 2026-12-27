import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../core/config/app_config.dart';
import '../core/providers/app_state_provider.dart';
import '../core/theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class DiseaseGuidanceScreen extends StatefulWidget {
  final String? initialCrop;
  const DiseaseGuidanceScreen({super.key, this.initialCrop});

  @override
  State<DiseaseGuidanceScreen> createState() => _DiseaseGuidanceScreenState();
}

class _DiseaseGuidanceScreenState extends State<DiseaseGuidanceScreen> {
  final _picker = ImagePicker();
  String _crop = 'paddy';
  List<Map<String, dynamic>> _cropDiseases = [];
  final Set<String> _selectedSymptoms = {};
  List<Map<String, dynamic>> _matches = [];

  Uint8List? _imageBytes;
  String? _imageName;
  bool _loading = false;
  bool _hasAnalyzed = false;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppStateProvider>();
    _crop = widget.initialCrop ?? state.currentUser?.primaryCrop ?? 'paddy';
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadCropDiseases());
  }

  Future<void> _loadCropDiseases() async {
    final state = context.read<AppStateProvider>();
    List<Map<String, dynamic>> items = [];
    if (state.isOnline) {
      try {
        final resp = await state.api.get(
          '/api/diseases',
          query: {'crop': _crop, 'lang': state.language},
        );
        items = ((resp['items'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      } catch (_) {}
    }

    if (items.isEmpty) {
      final lang = state.language;
      items = ((state.cache.offlineBundle['disease_guides'] as List?) ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .where((d) => d['crop_slug'] == _crop)
          .map((d) => {
                'code': d['code'],
                'name': d['name_$lang'] ?? d['name_en'],
                'category': d['category'],
                'severity': d['severity'],
                'causes': d['causes_$lang'] ?? d['causes_en'],
                'prevention': d['prevention_$lang'] ?? d['prevention_en'],
                'management': d['management_$lang'] ?? d['management_en'],
                'symptoms': ((d['symptoms'] as List?) ?? [])
                    .whereType<Map>()
                    .map((s) => {'key': s['key'], 'label': s[lang] ?? s['en']})
                    .toList(),
              })
          .toList();
    }

    if (mounted) {
      setState(() {
        _cropDiseases = items;
        _selectedSymptoms.clear();
        _matches = [];
        _hasAnalyzed = false;
      });
    }
  }

  Future<void> _pickImage() async {
    try {
      final picked = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 1024);
      if (picked != null) {
        final bytes = await picked.readAsBytes();
        setState(() {
          _imageBytes = bytes;
          _imageName = picked.name;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not pick image: $e')),
        );
      }
    }
  }

  Future<void> _diagnose() async {
    final state = context.read<AppStateProvider>();
    setState(() => _loading = true);
    List<Map<String, dynamic>> matches = [];

    if (state.isOnline) {
      try {
        Map<String, dynamic> resp;
        if (_imageBytes != null && _imageName != null) {
          resp = await state.api.postMultipartDisease(
            crop: _crop,
            symptoms: _selectedSymptoms.toList(),
            language: state.language,
            imageBytes: _imageBytes,
            filename: _imageName,
          );
        } else {
          resp = await state.api.post('/api/diseases/diagnose', body: {
            'crop': _crop,
            'symptoms': _selectedSymptoms.toList(),
            'language': state.language,
          });
        }
        matches = ((resp['possible_matches'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      } catch (_) {}
    }

    if (matches.isEmpty) {
      matches = _cropDiseases.map((d) {
        final keys = ((d['symptoms'] as List?) ?? [])
            .whereType<Map>()
            .map((s) => s['key'].toString())
            .toSet();
        final overlap = keys.intersection(_selectedSymptoms);
        return {
          ...d,
          'symptom_match_count': overlap.length,
          'symptom_total_count': keys.length,
        };
      }).toList()
        ..sort((a, b) =>
            (b['symptom_match_count'] as int).compareTo(a['symptom_match_count'] as int));
    }

    if (mounted) {
      setState(() {
        _matches = matches;
        _hasAnalyzed = true;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppStateProvider>();
    final l10n = state.l10n;

    final allSymptoms = <String, String>{};
    for (final d in _cropDiseases) {
      for (final s in ((d['symptoms'] as List?) ?? []).whereType<Map>()) {
        allSymptoms[s['key'].toString()] = s['label'].toString();
      }
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.t('diseases'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          NoticeBanner(
            title: 'Symptom-Based Guidance (No AI Image Model)',
            message: l10n.t('symptom_banner'),
            icon: Icons.info_outline_rounded,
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
                    decoration: const InputDecoration(labelText: 'Select Crop'),
                    items: AppConfig.supportedCrops
                        .map((slug) => DropdownMenuItem(
                              value: slug,
                              child: Text(AppConfig.cropName(slug, state.language)),
                            ))
                        .toList(),
                    onChanged: (v) {
                      setState(() => _crop = v ?? 'paddy');
                      _loadCropDiseases();
                    },
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Select Visible Symptoms:',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: allSymptoms.entries.map((e) {
                      final selected = _selectedSymptoms.contains(e.key);
                      return FilterChip(
                        label: Text(e.value, style: const TextStyle(fontSize: 12.5)),
                        selected: selected,
                        selectedColor: AppTheme.primaryGreen,
                        checkmarkColor: Colors.white,
                        labelStyle: TextStyle(
                          color: selected ? Colors.white : AppTheme.textPrimary,
                        ),
                        onSelected: (on) {
                          setState(() {
                            if (on) {
                              _selectedSymptoms.add(e.key);
                            } else {
                              _selectedSymptoms.remove(e.key);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: _pickImage,
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: Text(
                      _imageName == null ? l10n.t('upload_photo') : 'Attached: $_imageName',
                    ),
                  ),
                  if (_imageBytes != null) ...[
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.memory(_imageBytes!, height: 150, fit: BoxFit.cover),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Photo attached for reference only — diagnosis uses your selected symptoms.',
                      style: TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
                    ),
                  ],
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _loading ? null : _diagnose,
                    icon: const Icon(Icons.search_rounded),
                    label: Text(l10n.t('diagnose')),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (_hasAnalyzed)
            ..._matches.map((m) {
              final count = m['symptom_match_count'] ?? 0;
              final total = m['symptom_total_count'] ?? 0;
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
                            Expanded(
                              child: Text(
                                (m['name'] ?? '').toString(),
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                              ),
                            ),
                            StatusBadge(
                              label: (m['category'] ?? '').toString().toUpperCase(),
                              icon: Icons.bug_report_outlined,
                              backgroundColor: AppTheme.softAmber,
                              foregroundColor: AppTheme.harvestGold,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Matched $count of $total listed symptoms • Severity: ${m['severity']}',
                          style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
                        ),
                        const Divider(height: 18),
                        _kv('Possible Causes', m['causes']?.toString() ?? ''),
                        const SizedBox(height: 8),
                        _kv('Prevention', m['prevention']?.toString() ?? ''),
                        const SizedBox(height: 8),
                        _kv('Management', m['management']?.toString() ?? ''),
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _kv(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: AppTheme.primaryGreen)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontSize: 13.5, height: 1.42)),
      ],
    );
  }
}
