import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/providers/app_state_provider.dart';
import '../core/theme/app_theme.dart';
import 'onboarding_screen.dart';

class LanguageSelectionScreen extends StatelessWidget {
  final bool isFirstRun;

  const LanguageSelectionScreen({super.key, this.isFirstRun = false});

  static const _options = [
    ('en', 'English', 'Smart Farming Assistant', 'EN'),
    ('ta', 'தமிழ் (Tamil)', 'ஸ்மார்ட் வேளாண்மை உதவியாளர்', 'த'),
    ('hi', 'हिन्दी (Hindi)', 'स्मार्ट कृषि सहायक', 'हि'),
  ];

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppStateProvider>();
    final l10n = state.l10n;

    return Scaffold(
      appBar: isFirstRun ? null : AppBar(title: Text(l10n.t('choose_language'))),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (isFirstRun) ...[
                    const Center(
                      child: CircleAvatar(
                        radius: 34,
                        backgroundColor: AppTheme.softMint,
                        child: Icon(
                          Icons.translate_rounded,
                          size: 36,
                          color: AppTheme.primaryGreen,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      l10n.t('choose_language'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'English • தமிழ் • हिन्दी',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 28),
                  ],
                  ..._options.map((opt) {
                    final selected = state.language == opt.$1;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => state.setLanguage(opt.$1),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: selected ? AppTheme.softMint : AppTheme.surfaceWhite,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: selected ? AppTheme.primaryGreen : AppTheme.borderSubtle,
                              width: selected ? 2 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 24,
                                backgroundColor: selected
                                    ? AppTheme.primaryGreen
                                    : AppTheme.softMint,
                                child: Text(
                                  opt.$4,
                                  style: TextStyle(
                                    color: selected ? Colors.white : AppTheme.primaryGreen,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      opt.$2,
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      opt.$3,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                selected
                                    ? Icons.check_circle_rounded
                                    : Icons.radio_button_unchecked_rounded,
                                color: selected ? AppTheme.primaryGreen : AppTheme.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 18),
                  ElevatedButton.icon(
                    onPressed: () {
                      if (isFirstRun) {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(builder: (_) => const OnboardingScreen()),
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l10n.t('language_changed'))),
                        );
                        Navigator.of(context).pop();
                      }
                    },
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: Text(isFirstRun ? l10n.t('continue_btn') : l10n.t('save')),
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
