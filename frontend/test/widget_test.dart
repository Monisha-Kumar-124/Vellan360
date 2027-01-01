import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vellan360/core/l10n/app_localizations.dart';
import 'package:vellan360/core/providers/app_state_provider.dart';
import 'package:vellan360/core/services/offline_assistant_service.dart';
import 'package:vellan360/core/services/voice_service.dart';
import 'package:vellan360/core/theme/app_theme.dart';
import 'package:vellan360/screens/disease_guidance_screen.dart';
import 'package:vellan360/screens/fertilizer_guide_screen.dart';
import 'package:vellan360/screens/language_selection_screen.dart';
import 'package:vellan360/screens/marketplace_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('AppLocalizations returns EN, TA, and HI translations', () {
    expect(const AppLocalizations('en').t('marketplace'), 'Marketplace');
    expect(const AppLocalizations('ta').t('marketplace'), 'சந்தை விலைகள்');
    expect(const AppLocalizations('hi').t('marketplace'), 'बाजार भाव');
  });

  test('OfflineAssistantService classifies EN/TA/HI intents honestly', () {
    final svc = OfflineAssistantService();
    final mockBundle = {
      'crops': [
        {
          'slug': 'paddy',
          'name_en': 'Paddy',
          'name_ta': 'நெல்',
          'name_hi': 'धान',
          'duration_days': '120 days',
          'season_en': 'Kharif',
          'soil_en': 'Clay',
          'pest_prevention_en': 'Use resistant varieties',
          'pest_prevention_ta': 'எதிர்ப்பு இரகங்கள்',
          'pest_prevention_hi': 'प्रतिरोधी किस्में',
        }
      ],
      'fertilizer_guides': [
        {
          'crop_slug': 'paddy',
          'guidance_en': 'Use organic matter first.',
          'nutrients_info_en': 'Balanced NPK.',
          'organic_alternatives_en': 'FYM and Azospirillum.',
          'lab_disclaimer_en': 'Test soil via Soil Health Card.',
        }
      ],
      'disease_guides': [],
      'schemes': [
        {
          'name_en': 'PM-KISAN',
          'benefits_en': '₹6,000/year',
          'official_url': 'https://pmkisan.gov.in/',
        }
      ],
      'market_prices': [
        {
          'crop_slug': 'paddy',
          'crop_name_en': 'Paddy',
          'market_name': 'Thanjavur',
          'price_per_kg': 23.5,
          'price_per_quintal': 2350,
        }
      ],
    };

    final fert = svc.answerOffline(
      query: 'What fertilizer for paddy?',
      requestedLang: 'en',
      offlineBundle: mockBundle,
      defaultCrop: 'paddy',
    );
    expect(fert.intent, 'fertilizer_advice');
    expect(fert.source, 'offline_knowledge_base');
    expect(fert.responseText, contains('Soil Health Card'));

    final taPest = svc.answerOffline(
      query: 'நெல் பூச்சி தடுப்பு',
      requestedLang: 'ta',
      offlineBundle: mockBundle,
      defaultCrop: 'paddy',
    );
    expect(taPest.detectedLanguage, 'ta');
    expect(taPest.intent, 'pest_disease');

    final hiScheme = svc.answerOffline(
      query: 'सरकारी योजनाएं बताएं',
      requestedLang: 'hi',
      offlineBundle: mockBundle,
      defaultCrop: 'paddy',
    );
    expect(hiScheme.detectedLanguage, 'hi');
    expect(hiScheme.intent, 'government_schemes');
  });

  Widget wrap(Widget child, AppStateProvider state) {
    return ChangeNotifierProvider<AppStateProvider>.value(
      value: state,
      child: MaterialApp(theme: AppTheme.lightTheme(), home: child),
    );
  }

  Future<AppStateProvider> initStateProvider(WidgetTester tester) async {
    final state = AppStateProvider();
    await tester.runAsync(() async {
      await state.cache.init();
    });
    return state;
  }

  testWidgets('LanguageSelectionScreen switches active language', (tester) async {
    final state = await initStateProvider(tester);
    await tester.pumpWidget(wrap(const LanguageSelectionScreen(isFirstRun: true), state));
    expect(find.text('English'), findsOneWidget);
    expect(find.text('தமிழ் (Tamil)'), findsOneWidget);
    expect(find.text('हिन्दी (Hindi)'), findsOneWidget);
    await tester.tap(find.text('தமிழ் (Tamil)'));
    await tester.pumpAndSettle();
    expect(state.language, 'ta');
  });

  testWidgets('FertilizerGuideScreen shows Soil Health Card educational disclaimer', (tester) async {
    final state = await initStateProvider(tester);
    await tester.pumpWidget(wrap(const FertilizerGuideScreen(), state));
    await tester.pumpAndSettle();
    expect(find.textContaining('Educational Guidance Only'), findsOneWidget);
    expect(find.textContaining('Soil Health Card'), findsOneWidget);
  });

  testWidgets('DiseaseGuidanceScreen shows honest symptom-based disclaimer', (tester) async {
    final state = await initStateProvider(tester);
    await tester.pumpWidget(wrap(const DiseaseGuidanceScreen(), state));
    await tester.pumpAndSettle();
    expect(find.textContaining('Symptom-Based Guidance'), findsOneWidget);
  });

  testWidgets('MarketplaceScreen shows Demonstration Sample Data banner', (tester) async {
    final state = await initStateProvider(tester);
    await tester.pumpWidget(wrap(const Scaffold(body: MarketplaceScreen()), state));
    await tester.pumpAndSettle();
    expect(find.textContaining('Demonstration Sample Data'), findsOneWidget);
  });

  test('VoiceService returns BCP-47 locales for Web and underscore for mobile', () {
    final voice = VoiceService();
    expect(voice.localeForLanguage('ta', forWeb: true), 'ta-IN');
    expect(voice.localeForLanguage('hi', forWeb: true), 'hi-IN');
    expect(voice.localeForLanguage('en', forWeb: true), 'en-IN');
    expect(voice.localeForLanguage('ta', forWeb: false), 'ta_IN');
    expect(voice.ttsCodeForLanguage('ta'), 'ta-IN');
    expect(voice.ttsCodeForLanguage('hi'), 'hi-IN');
    expect(voice.webPlaybackRateFromTtsRate(0.48), closeTo(1.0, 0.01));
    expect(voice.webPlaybackRateFromTtsRate(0.25), greaterThanOrEqualTo(0.75));
    expect(voice.webPlaybackRateFromTtsRate(0.80), lessThanOrEqualTo(1.5));
  });
}
