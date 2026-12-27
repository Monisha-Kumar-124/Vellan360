import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/models/models.dart';
import '../core/providers/app_state_provider.dart';
import '../core/theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class WeatherForecastScreen extends StatefulWidget {
  const WeatherForecastScreen({super.key});

  @override
  State<WeatherForecastScreen> createState() => _WeatherForecastScreenState();
}

class _WeatherForecastScreenState extends State<WeatherForecastScreen> {
  final _cityCtrl = TextEditingController();
  WeatherSnapshot? _weather;
  bool _loading = false;
  bool _apiConfigured = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppStateProvider>();
    _cityCtrl.text = state.currentUser != null
        ? '${state.currentUser!.district}, ${state.currentUser!.state}'
        : 'Thanjavur, Tamil Nadu';
    _weather = state.lastWeather;
    _apiConfigured = state.weatherApiConfigured;
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchWeather());
  }

  Future<void> _fetchWeather() async {
    final state = context.read<AppStateProvider>();
    setState(() => _loading = true);
    try {
      final resp = await state.api.get(
        '/api/weather',
        query: {'location': _cityCtrl.text.trim()},
      );
      _apiConfigured = resp['weather_api_configured'] == true;
      _statusMessage = resp['message']?.toString();
      if (resp['weather'] is Map<String, dynamic>) {
        final w = WeatherSnapshot.fromJson(resp['weather'] as Map<String, dynamic>);
        _weather = w;
        state.lastWeather = w;
        await state.cache.cacheWeather(w);
      }
    } catch (e) {
      final cached = state.cache.getCachedWeather();
      _weather = cached;
      _statusMessage = cached != null
          ? 'Offline or unreachable — showing previously cached forecast.'
          : 'Unable to fetch live weather ($e). No cached data saved yet.';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _cityCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppStateProvider>();
    final l10n = state.l10n;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.t('weather'))),
      body: RefreshIndicator(
        onRefresh: _fetchWeather,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _cityCtrl,
                    onSubmitted: (_) => _fetchWeather(),
                    decoration: const InputDecoration(
                      labelText: 'Location (City, State)',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: _loading ? null : _fetchWeather,
                  child: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_loading)
              const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()))
            else if (_weather != null) ...[
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: AppTheme.skyGradient,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        StatusBadge(
                          label: _weather!.isCached ? l10n.t('cached_data') : l10n.t('live_data'),
                          icon: _weather!.isCached ? Icons.cached_rounded : Icons.sensors_rounded,
                          backgroundColor: Colors.white.withValues(alpha: 0.24),
                          foregroundColor: Colors.white,
                        ),
                        const Spacer(),
                        const Icon(Icons.wb_sunny_rounded, color: Colors.white, size: 32),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      _weather!.location,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${_weather!.temperatureC?.toStringAsFixed(1) ?? '--'}°C',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 48,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      _weather!.description,
                      style: const TextStyle(color: Color(0xFFE0F2FE), fontSize: 16),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _MetricTile(label: l10n.t('humidity'), value: '${_weather!.humidity ?? '--'}%'),
                        _MetricTile(label: l10n.t('wind'), value: '${_weather!.windSpeedMs ?? '--'} m/s'),
                        _MetricTile(label: l10n.t('rainfall'), value: '${_weather!.rainfallMm} mm'),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${l10n.t('last_updated')}: ${_weather!.lastUpdated}',
                      style: const TextStyle(color: Color(0xFFE0F2FE), fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              if (_weather!.forecast.isNotEmpty) ...[
                const SizedBox(height: 20),
                const SectionHeader(title: 'Upcoming Forecast'),
                const SizedBox(height: 10),
                ..._weather!.forecast.map(
                  (f) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: AppTheme.softSky,
                          child: Icon(Icons.cloud_outlined, color: AppTheme.skyBlue),
                        ),
                        title: Text(
                          '${f['dt_txt'] ?? ''}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text('${f['description'] ?? ''} • Rain: ${f['rain_mm'] ?? 0} mm'),
                        trailing: Text(
                          '${f['temp_c'] ?? '--'}°C',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.skyBlue,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ] else ...[
              NoticeBanner(
                title: _apiConfigured ? 'Weather Unavailable' : 'OpenWeatherMap Key Not Configured',
                message: _statusMessage ??
                    'Configure OPENWEATHER_API_KEY in backend/.env to enable live weather forecasts. API keys are never stored in the Flutter app.',
                icon: Icons.cloud_off_rounded,
                accentColor: AppTheme.skyBlue,
                backgroundColor: AppTheme.softSky,
              ),
            ],
            if (_statusMessage != null && _weather != null && _weather!.isCached) ...[
              const SizedBox(height: 12),
              NoticeBanner(
                title: 'Cached Weather Notice',
                message: _statusMessage!,
                icon: Icons.cached_rounded,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  const _MetricTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Color(0xFFBAE6FD), fontSize: 12)),
        Text(
          value,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16),
        ),
      ],
    );
  }
}
