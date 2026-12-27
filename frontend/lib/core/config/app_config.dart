/// Application-wide configuration constants.
class AppConfig {
  static const String appName = 'Vellan360';
  static const String appFullName =
      'Vellan360 – Smart Multilingual Agricultural Assistant';
  static const String tagline =
      'Smart Farming. Better Decisions. Stronger Harvests.';
  static const String version = '2.0.0';

  /// Default API base URL; override at build time with:
  /// `--dart-define=API_BASE_URL=https://your-server.example.com`
  static const String defaultApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:5000',
  );

  static const String demoEmail = 'farmer@vellan360.demo';
  static const String demoPassword = 'Vellan@123';

  static const List<String> supportedCrops = [
    'paddy',
    'groundnut',
    'sugarcane',
    'cotton',
    'tomato',
    'banana',
    'maize',
    'coconut',
  ];

  static const Map<String, String> cropDisplayNamesEn = {
    'paddy': 'Paddy (Rice)',
    'groundnut': 'Groundnut (Peanut)',
    'sugarcane': 'Sugarcane',
    'cotton': 'Cotton',
    'tomato': 'Tomato',
    'banana': 'Banana',
    'maize': 'Maize (Corn)',
    'coconut': 'Coconut',
  };

  static const Map<String, String> cropDisplayNamesTa = {
    'paddy': 'நெல்',
    'groundnut': 'நிலக்கடலை',
    'sugarcane': 'கரும்பு',
    'cotton': 'பருத்தி',
    'tomato': 'தக்காளி',
    'banana': 'வாழை',
    'maize': 'மக்காச்சோளம்',
    'coconut': 'தென்னை',
  };

  static const Map<String, String> cropDisplayNamesHi = {
    'paddy': 'धान (चावल)',
    'groundnut': 'मूंगफली',
    'sugarcane': 'गन्ना',
    'cotton': 'कपास',
    'tomato': 'टमाटर',
    'banana': 'केला',
    'maize': 'मक्का',
    'coconut': 'नारियल',
  };

  static String cropName(String slug, String lang) {
    final key = slug.toLowerCase();
    if (lang == 'ta') return cropDisplayNamesTa[key] ?? cropDisplayNamesEn[key] ?? slug;
    if (lang == 'hi') return cropDisplayNamesHi[key] ?? cropDisplayNamesEn[key] ?? slug;
    return cropDisplayNamesEn[key] ?? slug;
  }
}
