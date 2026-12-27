import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/config/app_config.dart';
import '../core/models/models.dart';
import '../core/providers/app_state_provider.dart';
import '../core/theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'conversation_history_screen.dart';
import 'crop_details_screen.dart';
import 'disease_guidance_screen.dart';
import 'fertilizer_guide_screen.dart';
import 'government_schemes_screen.dart';
import 'notifications_screen.dart';
import 'weather_forecast_screen.dart';

class HomeDashboardScreen extends StatefulWidget {
  final void Function(int tabIndex) onSelectTab;

  const HomeDashboardScreen({super.key, required this.onSelectTab});

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen> {
  List<Map<String, dynamic>> _marketPreview = [];
  List<ConversationEntry> _recentChats = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  Future<void> _loadData() async {
    final state = context.read<AppStateProvider>();
    final primaryCrop = state.currentUser?.primaryCrop ?? 'paddy';

    // Populate immediately from cache/offline bundle for snappy offline-first UX
    final offlinePrices = ((state.cache.offlineBundle['market_prices'] as List?) ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .where((p) => p['crop_slug'] == primaryCrop)
        .take(2)
        .toList();
    setState(() {
      _marketPreview = state.cache
          .getCachedMarket()
          .where((p) => p['crop_slug'] == primaryCrop)
          .take(2)
          .toList();
      if (_marketPreview.isEmpty) _marketPreview = offlinePrices;
      _recentChats = state.cache.getCachedHistory().take(3).toList();
    });

    if (state.isAuthenticated && state.isOnline) {
      try {
        final dash = await state.api.get('/api/dashboard', query: {'lang': state.language});
        final mItems = ((dash['market_summary']?['items'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        final chats = ((dash['recent_conversations'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => ConversationEntry.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (mounted) {
          setState(() {
            if (mItems.isNotEmpty) _marketPreview = mItems;
            _recentChats = chats;
          });
        }
      } catch (_) {}
    }
  }

  void _open(Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppStateProvider>();
    final l10n = state.l10n;
    final farmer = state.currentUser;
    final weather = state.lastWeather;
    final primaryCropSlug = farmer?.primaryCrop ?? 'paddy';
    final primaryCropName = AppConfig.cropName(primaryCropSlug, state.language);

    final shortcuts = [
      (
        l10n.t('assistant'),
        Icons.mic_rounded,
        AppTheme.primaryGreen,
        () => widget.onSelectTab(1),
      ),
      (
        l10n.t('crops'),
        Icons.grass_rounded,
        const Color(0xFF2E7D32),
        () => widget.onSelectTab(2),
      ),
      (
        l10n.t('weather'),
        Icons.wb_sunny_rounded,
        AppTheme.skyBlue,
        () => _open(const WeatherForecastScreen()),
      ),
      (
        l10n.t('fertilizer'),
        Icons.science_rounded,
        const Color(0xFF6A1B9A),
        () => _open(const FertilizerGuideScreen()),
      ),
      (
        l10n.t('schemes'),
        Icons.account_balance_rounded,
        AppTheme.harvestGold,
        () => _open(const GovernmentSchemesScreen()),
      ),
      (
        l10n.t('marketplace'),
        Icons.storefront_rounded,
        const Color(0xFF00796B),
        () => widget.onSelectTab(3),
      ),
    ];

    return RefreshIndicator(
      onRefresh: () async {
        await state.refreshConnectivity();
        await _loadData();
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Personalized Hero Welcome Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppTheme.heroGradient,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    StatusBadge(
                      label: state.isOnline ? l10n.t('online') : l10n.t('offline'),
                      icon: state.isOnline ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                      backgroundColor: Colors.white.withValues(alpha: 0.2),
                      foregroundColor: Colors.white,
                    ),
                    const Spacer(),
                    Text(
                      farmer != null ? '${farmer.district}, ${farmer.state}' : 'India',
                      style: const TextStyle(color: Color(0xFFD8F3DC), fontSize: 12.5),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  '${l10n.t('welcome_back')}, ${farmer?.fullName.split(' ').first ?? 'Farmer'}!',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.t('tagline'),
                  style: const TextStyle(color: Color(0xFFE8F5E9), fontSize: 13.5),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    ActionChip(
                      avatar: const Icon(Icons.grass_rounded, size: 18, color: AppTheme.primaryGreen),
                      label: Text('${l10n.t('primary_crop')}: $primaryCropName'),
                      backgroundColor: Colors.white,
                      labelStyle: const TextStyle(
                        color: AppTheme.primaryGreen,
                        fontWeight: FontWeight.w700,
                      ),
                      onPressed: () => _open(CropDetailsScreen(cropSlug: primaryCropSlug)),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.healing_rounded, size: 18, color: AppTheme.harvestGold),
                      label: Text(l10n.t('diseases')),
                      backgroundColor: AppTheme.softAmber,
                      labelStyle: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      onPressed: () => _open(const DiseaseGuidanceScreen()),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Weather Summary Card
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => _open(const WeatherForecastScreen()),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: AppTheme.skyGradient,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  const Icon(Icons.wb_cloudy_rounded, size: 44, color: Colors.white),
                  const SizedBox(width: 14),
                  Expanded(
                    child: weather != null
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    '${weather.temperatureC?.toStringAsFixed(1) ?? '--'}°C',
                                    style: const TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  StatusBadge(
                                    label: weather.isCached ? l10n.t('cached_data') : l10n.t('live_data'),
                                    icon: weather.isCached ? Icons.cached_rounded : Icons.sensors_rounded,
                                    backgroundColor: Colors.white.withValues(alpha: 0.24),
                                    foregroundColor: Colors.white,
                                  ),
                                ],
                              ),
                              Text(
                                '${weather.location} • ${weather.description}',
                                style: const TextStyle(color: Colors.white, fontSize: 13),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${l10n.t('humidity')}: ${weather.humidity ?? '--'}%  •  ${l10n.t('rainfall')}: ${weather.rainfallMm} mm',
                                style: const TextStyle(color: Color(0xFFE0F2FE), fontSize: 12),
                              ),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.t('weather'),
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 3),
                              const Text(
                                'Tap to view forecast or configure OPENWEATHER_API_KEY in backend/.env',
                                style: TextStyle(color: Color(0xFFE0F2FE), fontSize: 12.5),
                              ),
                            ],
                          ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: Colors.white),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Quick Actions Grid (6 required modules)
          SectionHeader(title: l10n.t('quick_actions')),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth > 620 ? 3 : 2;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: shortcuts.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: cols == 3 ? 2.1 : 1.75,
                ),
                itemBuilder: (ctx, i) {
                  final item = shortcuts[i];
                  return Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: item.$4,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: item.$3.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(item.$2, color: item.$3, size: 22),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              item.$1,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                                color: AppTheme.textPrimary,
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
          const SizedBox(height: 20),

          // Market Price Summary (clearly flagged as Demo Data)
          SectionHeader(
            title: l10n.t('marketplace'),
            actionLabel: l10n.t('view_all'),
            onAction: () => widget.onSelectTab(3),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: StatusBadge(
              label: l10n.t('demo_data_badge'),
              icon: Icons.info_outline_rounded,
              backgroundColor: AppTheme.softAmber,
              foregroundColor: AppTheme.harvestGold,
            ),
          ),
          const SizedBox(height: 10),
          ..._marketPreview.map((p) {
            final name = p['crop_name'] ??
                p['crop_name_${state.language}'] ??
                p['crop_name_en'] ??
                primaryCropName;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppTheme.softMint,
                    child: Icon(cropIconData(primaryCropSlug), color: AppTheme.primaryGreen),
                  ),
                  title: Text(
                    '$name — ${p['market_name'] ?? ''}',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  subtitle: Text('${p['district'] ?? ''}, ${p['state'] ?? ''}'),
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
                        style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 16),

          // Notifications Shortcut Card
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: AppTheme.softAmber,
                child: const Icon(Icons.notifications_active_outlined, color: AppTheme.harvestGold),
              ),
              title: Text(
                l10n.t('notifications'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                state.unreadNotifications > 0
                    ? '${state.unreadNotifications} unread agricultural alerts'
                    : 'All caught up with alerts & reminders',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => _open(const NotificationsScreen()),
            ),
          ),
          const SizedBox(height: 20),

          // Recent Assistant Conversations
          SectionHeader(
            title: l10n.t('recent_chats'),
            actionLabel: l10n.t('view_all'),
            onAction: () => _open(const ConversationHistoryScreen()),
          ),
          const SizedBox(height: 8),
          if (_recentChats.isEmpty)
            Card(
              child: ListTile(
                leading: const Icon(Icons.chat_bubble_outline_rounded, color: AppTheme.textSecondary),
                title: const Text('No conversations yet'),
                subtitle: const Text('Try asking the Voice Assistant a question in EN, TA, or HI.'),
                trailing: const Icon(Icons.arrow_forward_rounded),
                onTap: () => widget.onSelectTab(1),
              ),
            )
          else
            ..._recentChats.map(
              (c) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppTheme.softMint,
                      child: Icon(
                        c.inputMode == 'voice' ? Icons.mic_rounded : Icons.chat_rounded,
                        color: AppTheme.primaryGreen,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      c.queryText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${c.intent.replaceAll('_', ' ')} • ${c.source}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    onTap: () => _open(const ConversationHistoryScreen()),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
