import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/config/app_config.dart';
import '../core/providers/app_state_provider.dart';
import '../core/theme/app_theme.dart';
import '../widgets/agri_illustrations.dart';
import '../widgets/common_widgets.dart';
import 'language_selection_screen.dart';
import 'main_shell_screen.dart';
import 'registration_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await context.read<AppStateProvider>().login(
            _emailCtrl.text.trim(),
            _passwordCtrl.text,
          );
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainShellScreen()),
        (_) => false,
      );
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _fillDemo() {
    _emailCtrl.text = AppConfig.demoEmail;
    _passwordCtrl.text = AppConfig.demoPassword;
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppStateProvider>();
    final l10n = state.l10n;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        StatusBadge(
                          label: state.isOnline ? l10n.t('online') : l10n.t('offline'),
                          icon: state.isOnline ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
                          backgroundColor: state.isOnline ? AppTheme.softMint : AppTheme.softAmber,
                          foregroundColor: state.isOnline ? AppTheme.primaryGreen : AppTheme.harvestGold,
                        ),
                        IconButton(
                          tooltip: l10n.t('choose_language'),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const LanguageSelectionScreen()),
                          ),
                          icon: const Icon(Icons.translate_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const FarmLandscapeIllustration(height: 140, emblem: Icons.eco_rounded),
                    const SizedBox(height: 22),
                    Text(
                      '${l10n.t('app_name')} — ${l10n.t('login')}',
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.t('tagline'),
                      style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13.5),
                    ),
                    const SizedBox(height: 22),
                    if (_error != null) ...[
                      NoticeBanner(
                        title: 'Sign-in failed',
                        message: _error!,
                        icon: Icons.error_outline_rounded,
                        accentColor: AppTheme.dangerRed,
                        backgroundColor: const Color(0xFFFFEBEE),
                      ),
                      const SizedBox(height: 14),
                    ],
                    TextFormField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: l10n.t('email'),
                        prefixIcon: const Icon(Icons.email_outlined),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty || !v.contains('@')) {
                          return 'Enter a valid email address';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _passwordCtrl,
                      obscureText: _obscure,
                      decoration: InputDecoration(
                        labelText: l10n.t('password'),
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        suffixIcon: IconButton(
                          icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                          onPressed: () => setState(() => _obscure = !_obscure),
                        ),
                      ),
                      validator: (v) => (v == null || v.length < 6) ? 'Enter your password' : null,
                    ),
                    const SizedBox(height: 18),
                    ElevatedButton(
                      onPressed: _loading ? null : _submit,
                      child: _loading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : Text(l10n.t('login')),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _loading ? null : _fillDemo,
                      icon: const Icon(Icons.person_outline_rounded),
                      label: Text(l10n.t('demo_fill')),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const RegistrationScreen()),
                      ),
                      child: Text(l10n.t('no_account')),
                    ),
                    const Divider(height: 28),
                    TextButton.icon(
                      onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const MainShellScreen()),
                        (_) => false,
                      ),
                      icon: const Icon(Icons.offline_pin_outlined),
                      label: const Text('Explore Offline Knowledge Base'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
