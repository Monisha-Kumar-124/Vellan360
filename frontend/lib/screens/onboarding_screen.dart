import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/providers/app_state_provider.dart';
import '../core/theme/app_theme.dart';
import '../widgets/agri_illustrations.dart';
import 'login_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageController = PageController();
  int _index = 0;

  List<Map<String, dynamic>> _slides(String lang) {
    if (lang == 'ta') {
      return [
        {
          'icon': Icons.mic_rounded,
          'title': 'குரல் வழி வேளாண் உதவியாளர்',
          'body': 'தமிழ், ஆங்கிலம் மற்றும் இந்தியில் பேசி அல்லது தட்டச்சு செய்து பயிர் ஆலோசனைகளைப் பெறுங்கள்.',
        },
        {
          'icon': Icons.agriculture_rounded,
          'title': 'பயிர், உரம் மற்றும் நோய் வழிகாட்டி',
          'body': '8 முக்கிய பயிர்களுக்கான சாகுபடி முறைகள், இயற்கை உர மாற்றுகள் மற்றும் அறிகுறி வழி நோய் வழிகாட்டுதல்.',
        },
        {
          'icon': Icons.wifi_off_rounded,
          'title': 'ஆஃப்லைன் ஆதரவு & அரசுத் திட்டங்கள்',
          'body': 'இணையம் இல்லாத நேரத்திலும் சேமிக்கப்பட்ட அறிவு, சரிபார்க்கப்பட்ட அரசுத் திட்டங்கள் மற்றும் மாதிரி சந்தை விலைகளைப் பார்க்கலாம்.',
        },
      ];
    }
    if (lang == 'hi') {
      return [
        {
          'icon': Icons.mic_rounded,
          'title': 'बहुभाषी वॉइस कृषि सहायक',
          'body': 'हिन्दी, तमिल और अंग्रेज़ी में बोलकर या लिखकर खेती की सटीक जानकारी प्राप्त करें।',
        },
        {
          'icon': Icons.agriculture_rounded,
          'title': 'फसल, उर्वरक और रोग मार्गदर्शन',
          'body': '8 प्रमुख फसलों की खेती, जैविक उर्वरक विकल्प और लक्षण-आधारित रोग रोकथाम सलाह।',
        },
        {
          'icon': Icons.wifi_off_rounded,
          'title': 'ऑफ़लाइन सुविधा व सरकारी योजनाएं',
          'body': 'कम इंटरनेट में भी स्थानीय कृषि ज्ञान, सत्यापित सरकारी योजनाएं और मंडी भाव की तुलना।',
        },
      ];
    }
    return [
      {
        'icon': Icons.mic_rounded,
        'title': 'Multilingual Voice AI Assistant',
        'body': 'Speak or type in English, Tamil, or Hindi to get grounded crop, fertilizer, pest, weather, and scheme guidance.',
      },
      {
        'icon': Icons.agriculture_rounded,
        'title': 'Complete Crop & Soil Guidance',
        'body': 'Explore 8 core crops, educational fertilizer recommendations with organic alternatives, and symptom-based pest help.',
      },
      {
        'icon': Icons.wifi_off_rounded,
        'title': 'Offline-First & Verified Schemes',
        'body': 'Access local farming knowledge even with unstable connectivity, plus verified Indian government portals and market comparisons.',
      },
    ];
  }

  Future<void> _finish() async {
    await context.read<AppStateProvider>().completeOnboarding();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppStateProvider>();
    final slides = _slides(state.language);
    final l10n = state.l10n;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _finish,
                      child: Text(l10n.t('skip')),
                    ),
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      onPageChanged: (i) => setState(() => _index = i),
                      itemCount: slides.length,
                      itemBuilder: (ctx, i) {
                        final s = slides[i];
                        return Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            FarmLandscapeIllustration(
                              height: 210,
                              emblem: s['icon'] as IconData,
                            ),
                            const SizedBox(height: 32),
                            Text(
                              s['title'] as String,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              s['body'] as String,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 15,
                                height: 1.5,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      slides.length,
                      (i) => AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: _index == i ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _index == i
                              ? AppTheme.primaryGreen
                              : AppTheme.borderSubtle,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        if (_index < slides.length - 1) {
                          _pageController.nextPage(
                            duration: const Duration(milliseconds: 280),
                            curve: Curves.easeOut,
                          );
                        } else {
                          _finish();
                        }
                      },
                      child: Text(
                        _index == slides.length - 1
                            ? l10n.t('get_started')
                            : l10n.t('next'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
