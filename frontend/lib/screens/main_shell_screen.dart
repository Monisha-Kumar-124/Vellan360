import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/config/app_config.dart';
import '../core/providers/app_state_provider.dart';
import '../core/theme/app_theme.dart';
import 'conversation_history_screen.dart';
import 'crop_insights_screen.dart';
import 'disease_guidance_screen.dart';
import 'farmer_profile_screen.dart';
import 'fertilizer_guide_screen.dart';
import 'government_schemes_screen.dart';
import 'home_dashboard_screen.dart';
import 'marketplace_screen.dart';
import 'notifications_screen.dart';
import 'settings_screen.dart';
import 'voice_assistant_screen.dart';
import 'weather_forecast_screen.dart';

class MainShellScreen extends StatefulWidget {
  final int initialTab;
  const MainShellScreen({super.key, this.initialTab = 0});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  late int _selectedIndex;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialTab;
  }

  void _switchTab(int index) {
    setState(() => _selectedIndex = index);
  }

  void _open(Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppStateProvider>();
    final l10n = state.l10n;
    final isWide = MediaQuery.of(context).size.width >= 900;

    final tabs = [
      HomeDashboardScreen(onSelectTab: _switchTab),
      const VoiceAssistantScreen(),
      const CropInsightsScreen(),
      const MarketplaceScreen(),
      const FarmerProfileScreen(),
    ];

    final titles = [
      l10n.t('app_name'),
      l10n.t('assistant'),
      l10n.t('crops'),
      l10n.t('marketplace'),
      l10n.t('profile'),
    ];

    final drawer = Drawer(
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(gradient: AppTheme.heroGradient),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CircleAvatar(
                    radius: 28,
                    backgroundColor: Colors.white,
                    child: Icon(Icons.eco_rounded, color: AppTheme.primaryGreen, size: 32),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    state.currentUser?.fullName ?? AppConfig.appName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                    ),
                  ),
                  Text(
                    state.currentUser != null
                        ? '${state.currentUser!.district}, ${state.currentUser!.state}'
                        : AppConfig.tagline,
                    style: const TextStyle(color: Color(0xFFD8F3DC), fontSize: 12.5),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.wb_sunny_outlined),
              title: Text(l10n.t('weather')),
              onTap: () {
                Navigator.pop(context);
                _open(const WeatherForecastScreen());
              },
            ),
            ListTile(
              leading: const Icon(Icons.science_outlined),
              title: Text(l10n.t('fertilizer')),
              onTap: () {
                Navigator.pop(context);
                _open(const FertilizerGuideScreen());
              },
            ),
            ListTile(
              leading: const Icon(Icons.healing_outlined),
              title: Text(l10n.t('diseases')),
              onTap: () {
                Navigator.pop(context);
                _open(const DiseaseGuidanceScreen());
              },
            ),
            ListTile(
              leading: const Icon(Icons.account_balance_outlined),
              title: Text(l10n.t('schemes')),
              onTap: () {
                Navigator.pop(context);
                _open(const GovernmentSchemesScreen());
              },
            ),
            ListTile(
              leading: const Icon(Icons.history_rounded),
              title: Text(l10n.t('history')),
              onTap: () {
                Navigator.pop(context);
                _open(const ConversationHistoryScreen());
              },
            ),
            ListTile(
              leading: const Icon(Icons.notifications_outlined),
              title: Text(l10n.t('notifications')),
              trailing: state.unreadNotifications > 0
                  ? Badge(label: Text('${state.unreadNotifications}'))
                  : null,
              onTap: () {
                Navigator.pop(context);
                _open(const NotificationsScreen());
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: Text(l10n.t('settings')),
              onTap: () {
                Navigator.pop(context);
                _open(const SettingsScreen());
              },
            ),
          ],
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_selectedIndex]),
        actions: [
          IconButton(
            tooltip: l10n.t('notifications'),
            onPressed: () => _open(const NotificationsScreen()),
            icon: Badge(
              isLabelVisible: state.unreadNotifications > 0,
              label: Text('${state.unreadNotifications}'),
              child: const Icon(Icons.notifications_outlined),
            ),
          ),
          IconButton(
            tooltip: l10n.t('settings'),
            onPressed: () => _open(const SettingsScreen()),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      drawer: drawer,
      body: Row(
        children: [
          if (isWide)
            NavigationRail(
              selectedIndex: _selectedIndex,
              onDestinationSelected: _switchTab,
              labelType: NavigationRailLabelType.all,
              backgroundColor: AppTheme.surfaceWhite,
              destinations: [
                NavigationRailDestination(
                  icon: const Icon(Icons.home_outlined),
                  selectedIcon: const Icon(Icons.home_rounded),
                  label: Text(l10n.t('home')),
                ),
                NavigationRailDestination(
                  icon: const Icon(Icons.mic_none_rounded),
                  selectedIcon: const Icon(Icons.mic_rounded),
                  label: Text(l10n.t('assistant')),
                ),
                NavigationRailDestination(
                  icon: const Icon(Icons.grass_outlined),
                  selectedIcon: const Icon(Icons.grass_rounded),
                  label: Text(l10n.t('crops')),
                ),
                NavigationRailDestination(
                  icon: const Icon(Icons.storefront_outlined),
                  selectedIcon: const Icon(Icons.storefront_rounded),
                  label: Text(l10n.t('market')),
                ),
                NavigationRailDestination(
                  icon: const Icon(Icons.person_outline_rounded),
                  selectedIcon: const Icon(Icons.person_rounded),
                  label: Text(l10n.t('profile')),
                ),
              ],
            ),
          if (isWide) const VerticalDivider(width: 1, color: AppTheme.borderSubtle),
          Expanded(child: IndexedStack(index: _selectedIndex, children: tabs)),
        ],
      ),
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: _switchTab,
              destinations: [
                NavigationDestination(
                  icon: const Icon(Icons.home_outlined),
                  selectedIcon: const Icon(Icons.home_rounded),
                  label: l10n.t('home'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.mic_none_rounded),
                  selectedIcon: const Icon(Icons.mic_rounded),
                  label: l10n.t('assistant'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.grass_outlined),
                  selectedIcon: const Icon(Icons.grass_rounded),
                  label: l10n.t('crops'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.storefront_outlined),
                  selectedIcon: const Icon(Icons.storefront_rounded),
                  label: l10n.t('market'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.person_outline_rounded),
                  selectedIcon: const Icon(Icons.person_rounded),
                  label: l10n.t('profile'),
                ),
              ],
            ),
    );
  }
}
