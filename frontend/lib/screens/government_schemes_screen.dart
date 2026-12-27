import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/providers/app_state_provider.dart';
import '../core/theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class GovernmentSchemesScreen extends StatefulWidget {
  const GovernmentSchemesScreen({super.key});

  @override
  State<GovernmentSchemesScreen> createState() => _GovernmentSchemesScreenState();
}

class _GovernmentSchemesScreenState extends State<GovernmentSchemesScreen> {
  final _searchCtrl = TextEditingController();
  String _level = 'all';
  List<Map<String, dynamic>> _schemes = [];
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
        final resp = await state.api.get('/api/schemes', query: {'lang': state.language});
        items = ((resp['items'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        await state.cache.cacheSchemes(items);
      } catch (_) {}
    }

    if (items.isEmpty) {
      final lang = state.language;
      items = ((state.cache.offlineBundle['schemes'] as List?) ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .map((s) => {
                'code': s['code'],
                'level': s['level'],
                'state_name': s['state_name'],
                'name': s['name_$lang'] ?? s['name_en'],
                'description': s['description_$lang'] ?? s['description_en'],
                'eligibility': s['eligibility_$lang'] ?? s['eligibility_en'],
                'benefits': s['benefits_$lang'] ?? s['benefits_en'],
                'documents': s['documents_$lang'] ?? s['documents_en'],
                'application_process':
                    s['application_process_$lang'] ?? s['application_process_en'],
                'official_url': s['official_url'],
                'source_name': s['source_name'],
                'last_verified_date': s['last_verified_date'],
              })
          .toList();
    }

    if (mounted) {
      setState(() {
        _schemes = items;
        _loading = false;
      });
    }
  }

  Future<void> _openPortal(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open portal: $url')),
      );
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.watch<AppStateProvider>().l10n;
    final q = _searchCtrl.text.trim().toLowerCase();

    final filtered = _schemes.where((s) {
      if (_level != 'all' && s['level'] != _level) return false;
      if (q.isEmpty) return true;
      return '${s['name']} ${s['description']} ${s['state_name']}'.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.t('schemes'))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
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
                  children: ['all', 'central', 'state'].map((lvl) {
                    final selected = _level == lvl;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(lvl[0].toUpperCase() + lvl.substring(1)),
                        selected: selected,
                        labelStyle: TextStyle(
                          color: selected ? Colors.white : AppTheme.primaryGreen,
                        ),
                        onSelected: (_) => setState(() => _level = lvl),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                    itemCount: filtered.length,
                    itemBuilder: (ctx, i) {
                      final s = filtered[i];
                      final url = (s['official_url'] ?? '').toString();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Card(
                          child: ExpansionTile(
                            tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                            title: Text(
                              (s['name'] ?? '').toString(),
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  StatusBadge(
                                    label: '${(s['level'] ?? '').toString().toUpperCase()} • ${s['state_name'] ?? ''}',
                                    icon: Icons.account_balance_outlined,
                                  ),
                                  StatusBadge(
                                    label: '${l10n.t('verified_on')}: ${s['last_verified_date'] ?? ''}',
                                    icon: Icons.verified_rounded,
                                    backgroundColor: AppTheme.softSky,
                                    foregroundColor: AppTheme.skyBlue,
                                  ),
                                ],
                              ),
                            ),
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _section('Overview', s['description']),
                                    _section('Eligibility', s['eligibility']),
                                    _section('Benefits', s['benefits']),
                                    _section('Required Documents', s['documents']),
                                    _section('Application Process', s['application_process']),
                                    _section('Official Source', s['source_name']),
                                    const SizedBox(height: 10),
                                    if (url.isNotEmpty)
                                      SizedBox(
                                        width: double.infinity,
                                        child: ElevatedButton.icon(
                                          onPressed: () => _openPortal(url),
                                          icon: const Icon(Icons.open_in_new_rounded, size: 18),
                                          label: Text(l10n.t('open_official_site')),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _section(String title, dynamic value) {
    final text = (value ?? '').toString();
    if (text.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: AppTheme.primaryGreen,
            ),
          ),
          const SizedBox(height: 2),
          Text(text, style: const TextStyle(fontSize: 13.5, height: 1.42)),
        ],
      ),
    );
  }
}
