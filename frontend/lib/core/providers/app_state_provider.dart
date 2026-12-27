import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import '../config/app_config.dart';
import '../l10n/app_localizations.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../services/local_cache_service.dart';
import '../services/offline_assistant_service.dart';
import '../services/voice_service.dart';

/// Central ChangeNotifier managing auth, language, connectivity, offline cache, and sync.
class AppStateProvider extends ChangeNotifier {
  final LocalCacheService cache = LocalCacheService();
  final OfflineAssistantService offlineAssistant = OfflineAssistantService();
  final VoiceService voice = VoiceService();
  ApiClient api = ApiClient(baseUrl: AppConfig.resolveDefaultApiBaseUrl());

  StreamSubscription<List<ConnectivityResult>>? _connSub;

  bool initialized = false;
  bool isOnline = false;
  bool isSyncing = false;
  String language = 'en';
  bool onboardingDone = false;
  double ttsRate = 0.48;

  FarmerProfile? currentUser;
  WeatherSnapshot? lastWeather;
  String? weatherMessage;
  bool weatherApiConfigured = false;
  int unreadNotifications = 0;

  bool get isAuthenticated => currentUser != null && (api.token?.isNotEmpty ?? false);
  AppLocalizations get l10n => AppLocalizations(language);

  Future<void> initialize() async {
    await cache.init();
    language = cache.getLanguage();
    onboardingDone = cache.isOnboardingDone();
    ttsRate = cache.getTtsRate();
    final savedUrl = cache.getApiUrl() ?? AppConfig.defaultApiBaseUrl;
    final savedToken = cache.getToken();
    api = ApiClient(baseUrl: savedUrl, token: savedToken);
    currentUser = cache.getProfile();
    lastWeather = cache.getCachedWeather();

    // Probe real backend connectivity
    isOnline = await api.checkHealth();
    initialized = true;
    notifyListeners();

    // Listen to connectivity changes for automatic sync when connection returns
    _connSub = Connectivity().onConnectivityChanged.listen((results) async {
      final hasNet = results.any((r) => r != ConnectivityResult.none);
      if (hasNet) {
        final reachable = await api.checkHealth();
        if (reachable && !isOnline) {
          isOnline = true;
          notifyListeners();
          await syncAll();
        } else {
          isOnline = reachable;
          notifyListeners();
        }
      } else {
        isOnline = false;
        notifyListeners();
      }
    });

    if (isOnline) {
      unawaited(syncAll());
    }
  }

  @override
  void dispose() {
    _connSub?.cancel();
    super.dispose();
  }

  Future<void> setLanguage(String newLang, {bool syncServer = true}) async {
    if (!['en', 'ta', 'hi'].contains(newLang)) return;
    language = newLang;
    await cache.setLanguage(newLang);
    notifyListeners();

    if (syncServer && isAuthenticated && isOnline) {
      try {
        final resp = await api.put('/api/profile', body: {'preferred_language': newLang});
        currentUser = FarmerProfile.fromUserJson({
          'email': currentUser?.email ?? '',
          'profile': resp['profile'],
        });
        await cache.setProfile(currentUser);
      } catch (_) {}
    }
  }

  Future<void> completeOnboarding() async {
    onboardingDone = true;
    await cache.setOnboardingDone(true);
    notifyListeners();
  }

  Future<void> updateApiBaseUrl(String newUrl) async {
    final cleaned = newUrl.trim();
    if (cleaned.isEmpty) return;
    api.baseUrl = cleaned;
    await cache.setApiUrl(cleaned);
    isOnline = await api.checkHealth();
    notifyListeners();
    if (isOnline) await syncAll();
  }

  Future<void> updateTtsRate(double rate) async {
    ttsRate = rate;
    await cache.setTtsRate(rate);
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    final resp = await api.post('/api/auth/login', body: {'email': email, 'password': password});
    api.token = resp['token'] as String?;
    await cache.setToken(api.token);
    currentUser = FarmerProfile.fromUserJson(resp['user'] as Map<String, dynamic>);
    await cache.setProfile(currentUser);
    isOnline = true;
    notifyListeners();
    await syncAll();
  }

  Future<void> register(Map<String, dynamic> payload) async {
    final resp = await api.post('/api/auth/register', body: payload);
    api.token = resp['token'] as String?;
    await cache.setToken(api.token);
    currentUser = FarmerProfile.fromUserJson(resp['user'] as Map<String, dynamic>);
    await cache.setProfile(currentUser);
    language = currentUser!.preferredLanguage;
    await cache.setLanguage(language);
    isOnline = true;
    notifyListeners();
    await syncAll();
  }

  Future<void> updateProfile(Map<String, dynamic> payload) async {
    final resp = await api.put('/api/profile', body: payload);
    currentUser = FarmerProfile.fromUserJson({
      'email': currentUser?.email ?? '',
      'profile': resp['profile'],
    });
    await cache.setProfile(currentUser);
    if (payload['preferred_language'] != null) {
      language = currentUser!.preferredLanguage;
      await cache.setLanguage(language);
    }
    notifyListeners();
  }

  Future<void> logout() async {
    try {
      if (isOnline && api.token != null) {
        await api.post('/api/auth/logout');
      }
    } catch (_) {}
    api.token = null;
    currentUser = null;
    unreadNotifications = 0;
    await cache.setToken(null);
    await cache.setProfile(null);
    notifyListeners();
  }

  Future<void> refreshConnectivity() async {
    isOnline = await api.checkHealth();
    notifyListeners();
    if (isOnline) await syncAll();
  }

  Future<void> syncAll() async {
    if (isSyncing) return;
    isSyncing = true;
    notifyListeners();
    try {
      final cropsResp = await api.get('/api/crops', query: {'lang': language});
      final crops = ((cropsResp['items'] as List?) ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      if (crops.isNotEmpty) await cache.cacheCrops(crops);

      final schemesResp = await api.get('/api/schemes', query: {'lang': language});
      final schemes = ((schemesResp['items'] as List?) ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      if (schemes.isNotEmpty) await cache.cacheSchemes(schemes);

      final marketResp = await api.get('/api/marketplace/prices', query: {'lang': language});
      final market = ((marketResp['items'] as List?) ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      if (market.isNotEmpty) await cache.cacheMarket(market);

      final loc = currentUser != null
          ? '${currentUser!.district}, ${currentUser!.state}'
          : 'Thanjavur, Tamil Nadu';
      final wResp = await api.get('/api/weather', query: {'location': loc});
      weatherApiConfigured = wResp['weather_api_configured'] == true;
      weatherMessage = wResp['message']?.toString();
      if (wResp['weather'] is Map<String, dynamic>) {
        lastWeather = WeatherSnapshot.fromJson(wResp['weather'] as Map<String, dynamic>);
        await cache.cacheWeather(lastWeather!);
      }

      if (isAuthenticated) {
        final notifResp = await api.get('/api/notifications', query: {'lang': language});
        unreadNotifications = (notifResp['unread_count'] as num?)?.toInt() ?? 0;

        final histResp = await api.get('/api/assistant/history', query: {'limit': '30'});
        final hist = ((histResp['items'] as List?) ?? [])
            .whereType<Map>()
            .map((e) => ConversationEntry.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        await cache.cacheHistory(hist);
      }
      isOnline = true;
    } catch (_) {
      isOnline = await api.checkHealth();
    } finally {
      isSyncing = false;
      notifyListeners();
    }
  }

  Future<ConversationEntry> askAssistant({
    required String query,
    String inputMode = 'text',
  }) async {
    if (isOnline) {
      try {
        final resp = await api.post('/api/assistant/query', body: {
          'query': query,
          'language': language,
          'input_mode': inputMode,
        });
        final entry = ConversationEntry.fromJson(resp);
        await cache.appendLocalHistory(entry);
        return entry;
      } catch (_) {
        isOnline = false;
        notifyListeners();
      }
    }
    final offlineEntry = offlineAssistant.answerOffline(
      query: query,
      requestedLang: language,
      offlineBundle: cache.offlineBundle,
      defaultCrop: currentUser?.primaryCrop ?? 'paddy',
      cachedWeather: lastWeather,
      inputMode: inputMode,
    );
    await cache.appendLocalHistory(offlineEntry);
    return offlineEntry;
  }

  Future<void> clearLocalCache() async {
    await cache.clearCachedData();
    lastWeather = null;
    notifyListeners();
  }
}
