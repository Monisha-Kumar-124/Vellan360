/// Strongly-typed data models used across Vellan360 frontend.
class FarmerProfile {
  final int id;
  final int userId;
  final String email;
  final String fullName;
  final String phone;
  final String village;
  final String district;
  final String state;
  final String preferredLanguage;
  final String primaryCrop;

  FarmerProfile({
    required this.id,
    required this.userId,
    required this.email,
    required this.fullName,
    required this.phone,
    required this.village,
    required this.district,
    required this.state,
    required this.preferredLanguage,
    required this.primaryCrop,
  });

  factory FarmerProfile.fromUserJson(Map<String, dynamic> userJson) {
    final profile = (userJson['profile'] as Map<String, dynamic>?) ?? userJson;
    return FarmerProfile(
      id: (profile['id'] as num?)?.toInt() ?? 0,
      userId: (profile['user_id'] as num?)?.toInt() ?? (userJson['id'] as num?)?.toInt() ?? 0,
      email: (userJson['email'] ?? profile['email'] ?? '').toString(),
      fullName: (profile['full_name'] ?? 'Farmer').toString(),
      phone: (profile['phone'] ?? '').toString(),
      village: (profile['village'] ?? '').toString(),
      district: (profile['district'] ?? 'Thanjavur').toString(),
      state: (profile['state'] ?? 'Tamil Nadu').toString(),
      preferredLanguage: (profile['preferred_language'] ?? 'en').toString(),
      primaryCrop: (profile['primary_crop'] ?? 'paddy').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'email': email,
        'full_name': fullName,
        'phone': phone,
        'village': village,
        'district': district,
        'state': state,
        'preferred_language': preferredLanguage,
        'primary_crop': primaryCrop,
      };
}

class WeatherSnapshot {
  final String location;
  final String? country;
  final double? temperatureC;
  final double? feelsLikeC;
  final int? humidity;
  final double? windSpeedMs;
  final double rainfallMm;
  final String condition;
  final String description;
  final bool isCached;
  final String lastUpdated;
  final List<Map<String, dynamic>> forecast;

  WeatherSnapshot({
    required this.location,
    this.country,
    this.temperatureC,
    this.feelsLikeC,
    this.humidity,
    this.windSpeedMs,
    this.rainfallMm = 0.0,
    this.condition = '',
    this.description = '',
    this.isCached = false,
    this.lastUpdated = '',
    this.forecast = const [],
  });

  factory WeatherSnapshot.fromJson(Map<String, dynamic> json) {
    return WeatherSnapshot(
      location: (json['location'] ?? '').toString(),
      country: json['country']?.toString(),
      temperatureC: (json['temperature_c'] as num?)?.toDouble(),
      feelsLikeC: (json['feels_like_c'] as num?)?.toDouble(),
      humidity: (json['humidity'] as num?)?.toInt(),
      windSpeedMs: (json['wind_speed_ms'] as num?)?.toDouble(),
      rainfallMm: (json['rainfall_mm'] as num?)?.toDouble() ?? 0.0,
      condition: (json['condition'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      isCached: json['is_cached'] == true,
      lastUpdated: (json['last_updated'] ?? '').toString(),
      forecast: ((json['forecast'] as List?) ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'location': location,
        'country': country,
        'temperature_c': temperatureC,
        'feels_like_c': feelsLikeC,
        'humidity': humidity,
        'wind_speed_ms': windSpeedMs,
        'rainfall_mm': rainfallMm,
        'condition': condition,
        'description': description,
        'is_cached': isCached,
        'last_updated': lastUpdated,
        'forecast': forecast,
      };
}

class ConversationEntry {
  final int? id;
  final String queryText;
  final String responseText;
  final String detectedLanguage;
  final String responseLanguage;
  final String intent;
  final double confidence;
  final String? matchedCrop;
  final String source;
  final String inputMode;
  final String createdAt;

  ConversationEntry({
    this.id,
    required this.queryText,
    required this.responseText,
    required this.detectedLanguage,
    required this.responseLanguage,
    required this.intent,
    this.confidence = 0.0,
    this.matchedCrop,
    required this.source,
    required this.inputMode,
    required this.createdAt,
  });

  factory ConversationEntry.fromJson(Map<String, dynamic> json) {
    return ConversationEntry(
      id: (json['id'] as num?)?.toInt() ?? (json['conversation_id'] as num?)?.toInt(),
      queryText: (json['query_text'] ?? json['query'] ?? '').toString(),
      responseText: (json['response_text'] ?? json['answer'] ?? '').toString(),
      detectedLanguage: (json['detected_language'] ?? 'en').toString(),
      responseLanguage: (json['response_language'] ?? 'en').toString(),
      intent: (json['detected_intent'] ?? json['intent'] ?? 'unknown').toString(),
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
      matchedCrop: json['matched_crop']?.toString(),
      source: (json['response_source'] ?? json['source'] ?? 'local_nlp_kb').toString(),
      inputMode: (json['input_mode'] ?? 'text').toString(),
      createdAt: (json['created_at'] ?? DateTime.now().toIso8601String()).toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'query_text': queryText,
        'response_text': responseText,
        'detected_language': detectedLanguage,
        'response_language': responseLanguage,
        'detected_intent': intent,
        'confidence': confidence,
        'matched_crop': matchedCrop,
        'response_source': source,
        'input_mode': inputMode,
        'created_at': createdAt,
      };
}
