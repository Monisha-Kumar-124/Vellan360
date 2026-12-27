import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/config/app_config.dart';
import '../core/providers/app_state_provider.dart';
import '../core/theme/app_theme.dart';
import 'language_selection_screen.dart';
import 'login_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _urlCtrl;

  @override
  void initState() {
    super.initState();
    _urlCtrl = TextEditingController(text: context.read<AppStateProvider>().api.baseUrl);
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppStateProvider>();
    final l10n = state.l10n;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.t('settings'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.translate_rounded, color: AppTheme.primaryGreen),
              title: Text(l10n.t('preferred_language')),
              subtitle: Text(
                state.language == 'ta'
                    ? 'தமிழ் (Tamil)'
                    : state.language == 'hi'
                        ? 'हिन्दी (Hindi)'
                        : 'English',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const LanguageSelectionScreen()),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Backend API Server URL',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _urlCtrl,
                    decoration: const InputDecoration(
                      hintText: 'http://localhost:5000',
                      prefixIcon: Icon(Icons.dns_outlined),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    onPressed: () async {
                      await state.updateApiBaseUrl(_urlCtrl.text);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              state.isOnline
                                  ? 'Connected to backend API!'
                                  : 'Backend unreachable — offline mode active.',
                            ),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.check_rounded),
                    label: const Text('Save & Test Connection'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Voice Playback Speed (TTS)',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  Slider(
                    value: state.ttsRate,
                    min: 0.25,
                    max: 0.8,
                    divisions: 11,
                    label: state.ttsRate.toStringAsFixed(2),
                    onChanged: (v) => state.updateTtsRate(v),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: state.isSyncing
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.sync_rounded, color: AppTheme.primaryGreen),
                  title: Text(l10n.t('sync_now')),
                  subtitle: Text(
                    state.isOnline ? 'Connected — tap to refresh cache' : 'Currently offline',
                  ),
                  onTap: () => state.refreshConnectivity(),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.cleaning_services_outlined, color: AppTheme.harvestGold),
                  title: Text(l10n.t('clear_cache')),
                  onTap: () async {
                    await state.clearLocalCache();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Cached data cleared.')),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: const ListTile(
              leading: Icon(Icons.info_outline_rounded, color: AppTheme.skyBlue),
              title: Text(AppConfig.appFullName),
              subtitle: Text('Version ${AppConfig.version} • Material 3 • Flask + SQLAlchemy'),
            ),
          ),
          if (state.isAuthenticated) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () async {
                await state.logout();
                if (!context.mounted) return;
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (_) => false,
                );
              },
              icon: const Icon(Icons.logout_rounded, color: AppTheme.dangerRed),
              label: Text(l10n.t('logout'), style: const TextStyle(color: AppTheme.dangerRed)),
              style: OutlinedButton.styleFrom(side: const BorderSide(color: AppTheme.dangerRed)),
            ),
          ],
        ],
      ),
    );
  }
}
