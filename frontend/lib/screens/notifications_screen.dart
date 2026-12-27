import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/providers/app_state_provider.dart';
import '../core/theme/app_theme.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final state = context.read<AppStateProvider>();
    setState(() => _loading = true);
    if (state.isAuthenticated && state.isOnline) {
      try {
        final resp = await state.api.get('/api/notifications', query: {'lang': state.language});
        _items = ((resp['items'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        state.unreadNotifications = (resp['unread_count'] as num?)?.toInt() ?? 0;
      } catch (_) {}
    } else {
      _items = [
        {
          'category': 'system',
          'title': 'Offline Knowledge Base Ready',
          'body': 'Crop insights, fertilizer guides, disease guidance, and verified scheme portals are available locally.',
          'is_read': true,
        },
        {
          'category': 'market',
          'title': 'Sample Market Data Notice',
          'body': 'Displayed market prices are labeled as demonstration data. Connect online and verify live rates on e-NAM.',
          'is_read': true,
        },
      ];
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _markAllRead() async {
    final state = context.read<AppStateProvider>();
    if (state.isAuthenticated && state.isOnline) {
      try {
        await state.api.post('/api/notifications/read-all');
        state.unreadNotifications = 0;
      } catch (_) {}
    }
    setState(() {
      for (final item in _items) {
        item['is_read'] = true;
      }
    });
  }

  IconData _iconFor(String cat) {
    switch (cat) {
      case 'weather':
        return Icons.wb_sunny_outlined;
      case 'crop':
        return Icons.grass_rounded;
      case 'scheme':
        return Icons.account_balance_outlined;
      case 'market':
        return Icons.storefront_outlined;
      default:
        return Icons.notifications_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.watch<AppStateProvider>().l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('notifications')),
        actions: [
          TextButton(
            onPressed: _markAllRead,
            child: Text(l10n.t('mark_all_read')),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _items.length,
                itemBuilder: (ctx, i) {
                  final n = _items[i];
                  final isRead = n['is_read'] == true;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      color: isRead ? AppTheme.surfaceWhite : AppTheme.softMint,
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: isRead ? AppTheme.softMint : AppTheme.primaryGreen,
                          child: Icon(
                            _iconFor((n['category'] ?? '').toString()),
                            color: isRead ? AppTheme.primaryGreen : Colors.white,
                          ),
                        ),
                        title: Text(
                          (n['title'] ?? '').toString(),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text((n['body'] ?? '').toString()),
                        ),
                        onTap: () async {
                          final state = context.read<AppStateProvider>();
                          final id = n['id'];
                          if (id != null && !isRead && state.isAuthenticated && state.isOnline) {
                            try {
                              await state.api.patch('/api/notifications/$id/read');
                              if (state.unreadNotifications > 0) state.unreadNotifications--;
                            } catch (_) {}
                          }
                          setState(() => n['is_read'] = true);
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
