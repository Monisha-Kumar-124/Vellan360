import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/models/models.dart';
import '../core/providers/app_state_provider.dart';
import '../core/theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class ConversationHistoryScreen extends StatefulWidget {
  const ConversationHistoryScreen({super.key});

  @override
  State<ConversationHistoryScreen> createState() =>
      _ConversationHistoryScreenState();
}

class _ConversationHistoryScreenState extends State<ConversationHistoryScreen> {
  final _searchCtrl = TextEditingController();
  List<ConversationEntry> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final state = context.read<AppStateProvider>();
    setState(() => _loading = true);
    List<ConversationEntry> items = state.cache.getCachedHistory();
    if (state.isAuthenticated && state.isOnline) {
      try {
        final resp = await state.api.get('/api/assistant/history', query: {'limit': '100'});
        items = ((resp['items'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => ConversationEntry.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        await state.cache.cacheHistory(items);
      } catch (_) {}
    }
    if (mounted) {
      setState(() {
        _items = items;
        _loading = false;
      });
    }
  }

  Future<void> _deleteItem(ConversationEntry entry) async {
    final state = context.read<AppStateProvider>();
    if (entry.id != null && state.isAuthenticated && state.isOnline) {
      try {
        await state.api.delete('/api/assistant/history/${entry.id}');
      } catch (_) {}
    }
    setState(() => _items.remove(entry));
    await state.cache.cacheHistory(_items);
  }

  Future<void> _clearAll() async {
    final state = context.read<AppStateProvider>();
    if (state.isAuthenticated && state.isOnline) {
      try {
        await state.api.delete('/api/assistant/history');
      } catch (_) {}
    }
    setState(() => _items.clear());
    await state.cache.cacheHistory([]);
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
    final filtered = query.isEmpty
        ? _items
        : _items
            .where((e) =>
                e.queryText.toLowerCase().contains(query) ||
                e.responseText.toLowerCase().contains(query) ||
                e.intent.toLowerCase().contains(query))
            .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('history')),
        actions: [
          if (_items.isNotEmpty)
            TextButton(
              onPressed: _clearAll,
              child: Text(l10n.t('clear_all')),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: l10n.t('search'),
                prefixIcon: const Icon(Icons.search_rounded),
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                    ? const Center(
                        child: Text(
                          'No matching conversation history found.',
                          style: TextStyle(color: AppTheme.textSecondary),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                          itemCount: filtered.length,
                          itemBuilder: (ctx, i) {
                            final item = filtered[i];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Card(
                                child: ExpansionTile(
                                  leading: CircleAvatar(
                                    backgroundColor: AppTheme.softMint,
                                    child: Icon(
                                      item.inputMode == 'voice'
                                          ? Icons.mic_rounded
                                          : Icons.chat_rounded,
                                      color: AppTheme.primaryGreen,
                                    ),
                                  ),
                                  title: Text(
                                    item.queryText,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                  subtitle: Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Wrap(
                                      spacing: 6,
                                      children: [
                                        StatusBadge(
                                          label: item.intent.replaceAll('_', ' '),
                                          icon: Icons.label_outline_rounded,
                                        ),
                                        StatusBadge(
                                          label: item.responseLanguage.toUpperCase(),
                                          icon: Icons.translate_rounded,
                                          backgroundColor: AppTheme.softSky,
                                          foregroundColor: AppTheme.skyBlue,
                                        ),
                                      ],
                                    ),
                                  ),
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.responseText,
                                            style: const TextStyle(height: 1.45),
                                          ),
                                          const SizedBox(height: 10),
                                          Row(
                                            children: [
                                              OutlinedButton.icon(
                                                onPressed: () => state.voice.speak(
                                                  item.responseText,
                                                  lang: item.responseLanguage,
                                                  rate: state.ttsRate,
                                                  apiBaseUrl: state.api.baseUrl,
                                                  isOnline: state.isOnline,
                                                  onError: (msg) {
                                                    if (!context.mounted) return;
                                                    ScaffoldMessenger.of(context).showSnackBar(
                                                      SnackBar(content: Text(msg)),
                                                    );
                                                  },
                                                ),
                                                icon: const Icon(Icons.volume_up_rounded, size: 18),
                                                label: Text(l10n.t('play_audio')),
                                              ),
                                              const Spacer(),
                                              IconButton(
                                                tooltip: 'Delete',
                                                onPressed: () => _deleteItem(item),
                                                icon: const Icon(
                                                  Icons.delete_outline_rounded,
                                                  color: AppTheme.dangerRed,
                                                ),
                                              ),
                                            ],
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
          ),
        ],
      ),
    );
  }
}
