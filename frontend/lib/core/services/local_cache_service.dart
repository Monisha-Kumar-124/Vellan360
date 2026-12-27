import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

/// Persists preferences, auth session, cached API payloads, and bundled offline KB.
class LocalCacheService {
  static const _kToken = 'vellan_token';
  static const _kProfile = 'vellan_profile';
  static const _kLanguage = 'vellan_lang';
  static const _kApiUrl = 'vellan_api_url';
  static const _kOnboardingDone = 'vellan_onboarding_done';
  static const _kWeather = 'vellan_cached_weather';
  static const _kMarket = 'vellan_cached_market';
  static const _kSchemes = 'vellan_cached_schemes';
  static const _kCrops = 'vellan_cached_crops';
  static const _kHistory = 'vellan_cached_history';
  static const _kTtsRate = 'vellan_tts_rate';

  SharedPreferences? _prefs;
  Map<String, dynamic>? _offlineBundle;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    await loadOfflineBundle();
  }

  Future<Map<String, dynamic>> loadOfflineBundle() async {
    if (_offlineBundle != null) return _offlineBundle!;
    try {
      final raw = await rootBundle.loadString('assets/data/offline_knowledge.json');
      _offlineBundle = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      _offlineBundle = {
        'crops': [],
        'fertilizer_guides': [],
        'disease_guides': [],
        'schemes': [],
        'market_prices': [],
        'disclaimers': {},
      };
    }
    return _offlineBundle!;
  }

  Map<String, dynamic> get offlineBundle => _offlineBundle ?? const {};

  String? getToken() => _prefs?.getString(_kToken);
  Future<void> setToken(String? token) async {
    if (token == null) {
      await _prefs?.remove(_kToken);
    } else {
      await _prefs?.setString(_kToken, token);
    }
  }

  String getLanguage() => _prefs?.getString(_kLanguage) ?? 'en';
  Future<void> setLanguage(String lang) async {
    await _prefs?.setString(_kLanguage, lang);
  }

  String? getApiUrl() => _prefs?.getString(_kApiUrl);
  Future<void> setApiUrl(String url) async {
    await _prefs?.setString(_kApiUrl, url);
  }

  bool isOnboardingDone() => _prefs?.getBool(_kOnboardingDone) ?? false;
  Future<void> setOnboardingDone(bool done) async {
    await _prefs?.setBool(_kOnboardingDone, done);
  }

  double getTtsRate() => _prefs?.getDouble(_kTtsRate) ?? 0.48;
  Future<void> setTtsRate(double rate) async {
    await _prefs?.setDouble(_kTtsRate, rate);
  }

  FarmerProfile? getProfile() {
    final raw = _prefs?.getString(_kProfile);
    if (raw == null) return null;
    try {
      return FarmerProfile.fromUserJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> setProfile(FarmerProfile? profile) async {
    if (profile == null) {
      await _prefs?.remove(_kProfile);
    } else {
      await _prefs?.setString(_kProfile, jsonEncode(profile.toJson()));
    }
  }

  WeatherSnapshot? getCachedWeather() {
    final raw = _prefs?.getString(_kWeather);
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      map['is_cached'] = true;
      return WeatherSnapshot.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  Future<void> cacheWeather(WeatherSnapshot weather) async {
    await _prefs?.setString(_kWeather, jsonEncode(weather.toJson()));
  }

  Future<void> cacheList(String key, List<Map<String, dynamic>> items) async {
    await _prefs?.setString(key, jsonEncode(items));
  }

  List<Map<String, dynamic>> getCachedList(String key) {
    final raw = _prefs?.getString(key);
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> cacheCrops(List<Map<String, dynamic>> items) => cacheList(_kCrops, items);
  List<Map<String, dynamic>> getCachedCrops() => getCachedList(_kCrops);

  Future<void> cacheSchemes(List<Map<String, dynamic>> items) => cacheList(_kSchemes, items);
  List<Map<String, dynamic>> getCachedSchemes() => getCachedList(_kSchemes);

  Future<void> cacheMarket(List<Map<String, dynamic>> items) => cacheList(_kMarket, items);
  List<Map<String, dynamic>> getCachedMarket() => getCachedList(_kMarket);

  List<ConversationEntry> getCachedHistory() {
    return getCachedList(_kHistory).map(ConversationEntry.fromJson).toList();
  }

  Future<void> cacheHistory(List<ConversationEntry> entries) async {
    await cacheList(_kHistory, entries.map((e) => e.toJson()).toList());
  }

  Future<void> appendLocalHistory(ConversationEntry entry) async {
    final current = getCachedHistory();
    current.insert(0, entry);
    await cacheHistory(current.take(60).toList());
  }

  Future<void> clearCachedData() async {
    await _prefs?.remove(_kWeather);
    await _prefs?.remove(_kMarket);
    await _prefs?.remove(_kSchemes);
    await _prefs?.remove(_kCrops);
    await _prefs?.remove(_kHistory);
  }
}
