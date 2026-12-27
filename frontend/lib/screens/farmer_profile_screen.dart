import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/config/app_config.dart';
import '../core/providers/app_state_provider.dart';
import '../core/theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'login_screen.dart';

class FarmerProfileScreen extends StatefulWidget {
  const FarmerProfileScreen({super.key});

  @override
  State<FarmerProfileScreen> createState() => _FarmerProfileScreenState();
}

class _FarmerProfileScreenState extends State<FarmerProfileScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _villageCtrl = TextEditingController();
  final _districtCtrl = TextEditingController();
  final _stateCtrl = TextEditingController();

  String _primaryCrop = 'paddy';
  String _lang = 'en';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _syncFields();
  }

  void _syncFields() {
    final user = context.read<AppStateProvider>().currentUser;
    if (user != null) {
      _nameCtrl.text = user.fullName;
      _phoneCtrl.text = user.phone;
      _villageCtrl.text = user.village;
      _districtCtrl.text = user.district;
      _stateCtrl.text = user.state;
      _primaryCrop = AppConfig.supportedCrops.contains(user.primaryCrop)
          ? user.primaryCrop
          : 'paddy';
      _lang = user.preferredLanguage;
    }
  }

  Future<void> _save() async {
    final state = context.read<AppStateProvider>();
    setState(() => _saving = true);
    try {
      await state.updateProfile({
        'full_name': _nameCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'village': _villageCtrl.text.trim(),
        'district': _districtCtrl.text.trim(),
        'state': _stateCtrl.text.trim(),
        'preferred_language': _lang,
        'primary_crop': _primaryCrop,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile saved successfully.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update profile: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _villageCtrl.dispose();
    _districtCtrl.dispose();
    _stateCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppStateProvider>();
    final l10n = state.l10n;
    final user = state.currentUser;

    if (user == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircleAvatar(
                radius: 40,
                backgroundColor: AppTheme.softMint,
                child: Icon(Icons.person_outline_rounded, size: 44, color: AppTheme.primaryGreen),
              ),
              const SizedBox(height: 16),
              const Text(
                'Browsing in Offline Guest Mode',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              const Text(
                'Sign in or register to personalize your weather, primary crop, notifications, and cloud conversation history.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () => Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                ),
                icon: const Icon(Icons.login_rounded),
                label: Text(l10n.t('login')),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: AppTheme.heroGradient,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              const CircleAvatar(
                radius: 30,
                backgroundColor: Colors.white,
                child: Icon(Icons.person_rounded, size: 34, color: AppTheme.primaryGreen),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.fullName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(user.email, style: const TextStyle(color: Color(0xFFD8F3DC))),
                    const SizedBox(height: 6),
                    StatusBadge(
                      label: '${user.district}, ${user.state}',
                      icon: Icons.location_on_outlined,
                      backgroundColor: Colors.white.withValues(alpha: 0.2),
                      foregroundColor: Colors.white,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _nameCtrl,
                  decoration: InputDecoration(labelText: l10n.t('full_name')),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _phoneCtrl,
                  decoration: InputDecoration(labelText: l10n.t('phone')),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _villageCtrl,
                  decoration: InputDecoration(labelText: l10n.t('village')),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _districtCtrl,
                        decoration: InputDecoration(labelText: l10n.t('district')),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _stateCtrl,
                        decoration: InputDecoration(labelText: l10n.t('state')),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _primaryCrop,
                  decoration: InputDecoration(labelText: l10n.t('primary_crop')),
                  items: AppConfig.supportedCrops
                      .map((s) => DropdownMenuItem(
                            value: s,
                            child: Text(AppConfig.cropName(s, state.language)),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _primaryCrop = v ?? 'paddy'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _lang,
                  decoration: InputDecoration(labelText: l10n.t('preferred_language')),
                  items: const [
                    DropdownMenuItem(value: 'en', child: Text('English')),
                    DropdownMenuItem(value: 'ta', child: Text('தமிழ் (Tamil)')),
                    DropdownMenuItem(value: 'hi', child: Text('हिन्दी (Hindi)')),
                  ],
                  onChanged: (v) => setState(() => _lang = v ?? 'en'),
                ),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(l10n.t('save')),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: () async {
            await state.logout();
            if (!context.mounted) return;
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const LoginScreen()),
              (_) => false,
            );
          },
          icon: const Icon(Icons.logout_rounded, color: AppTheme.dangerRed),
          label: Text(l10n.t('logout'), style: const TextStyle(color: AppTheme.dangerRed)),
          style: OutlinedButton.styleFrom(side: const BorderSide(color: AppTheme.dangerRed)),
        ),
      ],
    );
  }
}
