import '../models/models.dart';

/// Genuine local multilingual intent & knowledge lookup when offline.
/// Never claims to call cloud AI or fetch live weather/prices offline.
class OfflineAssistantService {
  static const Map<String, List<String>> _cropAliases = {
    'paddy': ['paddy', 'rice', 'nel', 'நெல்', 'धान', 'चावल'],
    'groundnut': ['groundnut', 'peanut', 'நிலக்கடலை', 'मूंगफली'],
    'sugarcane': ['sugarcane', 'cane', 'கரும்பு', 'गन्ना'],
    'cotton': ['cotton', 'பருத்தி', 'कपास'],
    'tomato': ['tomato', 'தக்காளி', 'टमाटर'],
    'banana': ['banana', 'வாழை', 'केला'],
    'maize': ['maize', 'corn', 'மக்காச்சோளம்', 'मक्का'],
    'coconut': ['coconut', 'தென்னை', 'नारियल'],
  };

  String detectLanguage(String text, String fallback) {
    if (RegExp(r'[\u0B80-\u0BFF]').hasMatch(text)) return 'ta';
    if (RegExp(r'[\u0900-\u097F]').hasMatch(text)) return 'hi';
    return fallback;
  }

  String _detectCrop(String query, String defaultCrop) {
    final lower = query.toLowerCase();
    for (final entry in _cropAliases.entries) {
      if (entry.value.any((alias) => lower.contains(alias))) {
        return entry.key;
      }
    }
    return defaultCrop;
  }

  String _detectIntent(String query) {
    final q = query.toLowerCase();
    if (_any(q, ['fertilizer', 'manure', 'urea', 'nutrient', 'உரம்', 'खाद', 'उर्वरक'])) {
      return 'fertilizer_advice';
    }
    if (_any(q, ['pest', 'disease', 'blight', 'blast', 'worm', 'பூச்சி', 'நோய்', 'कीट', 'रोग'])) {
      return 'pest_disease';
    }
    if (_any(q, ['weather', 'rain', 'rainfall', 'வானிலை', 'மழை', 'मौसम', 'बारिश'])) {
      return 'weather_query';
    }
    if (_any(q, ['scheme', 'subsidy', 'pm-kisan', 'pmfby', 'திட்டம்', 'மானியம்', 'योजना', 'सब्सिडी'])) {
      return 'government_schemes';
    }
    if (_any(q, ['market', 'price', 'mandi', 'rate', 'விலை', 'சந்தை', 'भाव', 'मंडी'])) {
      return 'market_prices';
    }
    if (_any(q, ['irrigation', 'water', 'drip', 'பாசனம்', 'நீர்', 'सिंचाई', 'पानी'])) {
      return 'irrigation_advice';
    }
    if (_any(q, ['harvest', 'store', 'அறுவடை', 'कटाई'])) {
      return 'harvesting_advice';
    }
    return 'crop_guidance';
  }

  bool _any(String text, List<String> terms) => terms.any(text.contains);

  ConversationEntry answerOffline({
    required String query,
    required String requestedLang,
    required Map<String, dynamic> offlineBundle,
    required String defaultCrop,
    WeatherSnapshot? cachedWeather,
    String inputMode = 'text',
  }) {
    final detectedLang = detectLanguage(query, requestedLang);
    final lang = requestedLang.isNotEmpty ? requestedLang : detectedLang;
    final intent = _detectIntent(query);
    final cropSlug = _detectCrop(query, defaultCrop);

    final crops = (offlineBundle['crops'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final ferts =
        (offlineBundle['fertilizer_guides'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final diseases =
        (offlineBundle['disease_guides'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final schemes = (offlineBundle['schemes'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final prices =
        (offlineBundle['market_prices'] as List?)?.cast<Map<String, dynamic>>() ?? [];

    final crop = crops.cast<Map<String, dynamic>?>().firstWhere(
          (c) => c?['slug'] == cropSlug,
          orElse: () => crops.isNotEmpty ? crops.first : null,
        );

    String answer;
    switch (intent) {
      case 'fertilizer_advice':
        final guide = ferts.cast<Map<String, dynamic>?>().firstWhere(
              (g) => g?['crop_slug'] == cropSlug,
              orElse: () => null,
            );
        if (guide != null) {
          answer =
              '[Offline Knowledge Base]\n${guide['guidance_$lang'] ?? guide['guidance_en']}\n\n'
              '• ${guide['nutrients_info_$lang'] ?? guide['nutrients_info_en']}\n'
              '• ${guide['organic_alternatives_$lang'] ?? guide['organic_alternatives_en']}\n\n'
              '${guide['lab_disclaimer_$lang'] ?? guide['lab_disclaimer_en']}';
        } else {
          answer = '[Offline Knowledge Base]\n${crop?['fertilizer_schedule_$lang'] ?? crop?['fertilizer_schedule_en'] ?? 'Crop data unavailable offline.'}';
        }
        break;

      case 'pest_disease':
        final list = diseases.where((d) => d['crop_slug'] == cropSlug).take(2).toList();
        final buffer = StringBuffer('[Offline Knowledge Base]\n');
        buffer.writeln(crop?['pest_prevention_$lang'] ?? crop?['pest_prevention_en'] ?? '');
        for (final d in list) {
          buffer.writeln(
              '\n• ${d['name_$lang'] ?? d['name_en']}: ${d['prevention_$lang'] ?? d['prevention_en']}');
        }
        answer = buffer.toString().trim();
        break;

      case 'weather_query':
        if (cachedWeather != null) {
          answer =
              '[Offline — Cached Weather]\n${cachedWeather.location}: ${cachedWeather.temperatureC ?? '--'}°C, '
              '${cachedWeather.description}, humidity ${cachedWeather.humidity ?? '--'}%, '
              'rain ${cachedWeather.rainfallMm} mm.\nLast updated: ${cachedWeather.lastUpdated}.\n'
              'Live weather updates require internet connectivity.';
        } else {
          answer =
              '[Offline Mode]\nLive weather is unavailable offline and no cached forecast is saved on this device yet. Connect to the internet to fetch OpenWeatherMap data.';
        }
        break;

      case 'government_schemes':
        final buf = StringBuffer('[Offline Knowledge Base — Verified Schemes]\n');
        for (final s in schemes.take(4)) {
          buf.writeln(
              '• ${s['name_$lang'] ?? s['name_en']}: ${s['benefits_$lang'] ?? s['benefits_en']} (${s['official_url']})');
        }
        answer = buf.toString().trim();
        break;

      case 'market_prices':
        final list = prices.where((p) => p['crop_slug'] == cropSlug).take(3).toList();
        final buf = StringBuffer('[Offline — Demonstration Sample Data]\n');
        for (final p in list) {
          buf.writeln(
              '• ${p['crop_name_$lang'] ?? p['crop_name_en']} — ${p['market_name']}: ₹${p['price_per_kg']}/kg (₹${p['price_per_quintal']}/quintal)');
        }
        buf.write('\nNot live mandi prices. Check e-NAM when online.');
        answer = buf.toString().trim();
        break;

      case 'irrigation_advice':
        answer =
            '[Offline Knowledge Base]\n${crop?['irrigation_$lang'] ?? crop?['irrigation_en'] ?? 'Connect online for guidance.'}';
        break;

      case 'harvesting_advice':
        answer =
            '[Offline Knowledge Base]\n${crop?['harvesting_$lang'] ?? crop?['harvesting_en'] ?? 'Connect online for guidance.'}';
        break;

      default:
        answer = crop != null
            ? '[Offline Knowledge Base]\n${crop['name_$lang'] ?? crop['name_en']} (${crop['duration_days']})\n'
                '• ${crop['season_$lang'] ?? crop['season_en']}\n'
                '• ${crop['soil_$lang'] ?? crop['soil_en']}'
            : '[Offline Knowledge Base]\nPlease connect online for full backend assistance.';
    }

    return ConversationEntry(
      queryText: query,
      responseText: answer,
      detectedLanguage: detectedLang,
      responseLanguage: lang,
      intent: intent,
      confidence: 0.72,
      matchedCrop: cropSlug,
      source: 'offline_knowledge_base',
      inputMode: inputMode,
      createdAt: DateTime.now().toIso8601String(),
    );
  }
}
