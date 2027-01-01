import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/models/models.dart';
import '../core/providers/app_state_provider.dart';
import '../core/theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'conversation_history_screen.dart';

class VoiceAssistantScreen extends StatefulWidget {
  const VoiceAssistantScreen({super.key});

  @override
  State<VoiceAssistantScreen> createState() => _VoiceAssistantScreenState();
}

class _VoiceAssistantScreenState extends State<VoiceAssistantScreen> {
  final _textCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  final List<ConversationEntry> _messages = [];
  bool _listening = false;
  bool _processing = false;
  String _recognizedPreview = '';
  String? _voiceError;
  int? _speakingIndex;
  bool _loadingAudio = false;

  List<String> _suggestions(String lang) {
    if (lang == 'ta') {
      return [
        'நிலக்கடலைக்கு எந்த உரம் பயன்படுத்த வேண்டும்?',
        'நெல் பூச்சி மற்றும் நோய் தடுப்பு முறைகள் என்ன?',
        'இன்றைய வானிலை என்ன?',
        'விவசாயிகளுக்கு என்ன அரசு திட்டங்கள் உள்ளன?',
      ];
    }
    if (lang == 'hi') {
      return [
        'मूंगफली के लिए कौन सी खाद उपयोग करें?',
        'धान में कीटों से बचाव कैसे करें?',
        'आज का मौसम कैसा है?',
        'किसानों के लिए कौन सी सरकारी योजनाएं हैं?',
      ];
    }
    return [
      'What fertilizer should I use for groundnut?',
      'How can I prevent pests in paddy?',
      "What is today's weather?",
      'How much rainfall is expected?',
      'What government schemes are available for farmers?',
    ];
  }

  Future<void> _toggleMic() async {
    final state = context.read<AppStateProvider>();
    if (_listening) {
      await state.voice.stopListening();
      setState(() => _listening = false);
      if (_recognizedPreview.trim().isNotEmpty) {
        await _sendQuery(_recognizedPreview.trim(), inputMode: 'voice');
      }
      return;
    }

    setState(() {
      _voiceError = null;
      _recognizedPreview = '';
    });

    final started = await state.voice.startListening(
      lang: state.language,
      onResult: (words, isFinal) {
        if (!mounted) return;
        setState(() {
          _recognizedPreview = words;
          _textCtrl.text = words;
        });
        if (isFinal && words.trim().isNotEmpty) {
          setState(() => _listening = false);
          _sendQuery(words.trim(), inputMode: 'voice');
        }
      },
      onError: (msg) {
        if (!mounted) return;
        setState(() {
          _listening = false;
          _voiceError = msg;
        });
      },
      onDone: () {
        if (!mounted || !_listening) return;
        final pending = _recognizedPreview.trim();
        setState(() => _listening = false);
        if (pending.isNotEmpty) {
          _sendQuery(pending, inputMode: 'voice');
        }
      },
    );
    if (mounted) setState(() => _listening = started);
  }

  Future<void> _sendQuery(String rawText, {String inputMode = 'text'}) async {
    final query = rawText.trim();
    if (query.isEmpty || _processing) return;
    final state = context.read<AppStateProvider>();

    setState(() {
      _processing = true;
      _voiceError = null;
      _textCtrl.clear();
      _recognizedPreview = '';
    });

    final reply = await state.askAssistant(query: query, inputMode: inputMode);
    if (!mounted) return;
    setState(() {
      _messages.add(reply);
      _processing = false;
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _toggleSpeak(int idx, ConversationEntry entry) async {
    final state = context.read<AppStateProvider>();
    if (_speakingIndex == idx) {
      await state.voice.stopSpeaking();
      if (mounted) {
        setState(() {
          _speakingIndex = null;
          _loadingAudio = false;
        });
      }
      return;
    }

    setState(() {
      _speakingIndex = idx;
      _loadingAudio = true;
      _voiceError = null;
    });
    await state.voice.speak(
      entry.responseText,
      lang: entry.responseLanguage,
      rate: state.ttsRate,
      apiBaseUrl: state.api.baseUrl,
      isOnline: state.isOnline,
      onComplete: () {
        if (mounted && _speakingIndex == idx) {
          setState(() {
            _speakingIndex = null;
            _loadingAudio = false;
          });
        }
      },
      onError: (msg) {
        if (!mounted) return;
        setState(() {
          _voiceError = msg;
          if (_speakingIndex == idx) {
            _speakingIndex = null;
            _loadingAudio = false;
          }
        });
      },
    );
    if (mounted && _speakingIndex == idx && _loadingAudio) {
      setState(() => _loadingAudio = false);
    }
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppStateProvider>();
    final l10n = state.l10n;
    final samples = _suggestions(state.language);

    return Column(
      children: [
        // Top Status & Language Bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              StatusBadge(
                label: state.isOnline ? 'NLP Engine Online' : 'Offline Knowledge Base',
                icon: state.isOnline ? Icons.psychology_rounded : Icons.offline_bolt_rounded,
                backgroundColor: state.isOnline ? AppTheme.softMint : AppTheme.softAmber,
                foregroundColor: state.isOnline ? AppTheme.primaryGreen : AppTheme.harvestGold,
              ),
              const Spacer(),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'en', label: Text('EN')),
                  ButtonSegment(value: 'ta', label: Text('த')),
                  ButtonSegment(value: 'hi', label: Text('हि')),
                ],
                selected: {state.language},
                onSelectionChanged: (sel) => state.setLanguage(sel.first),
                showSelectedIcon: false,
                style: ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  padding: WidgetStateProperty.all(const EdgeInsets.symmetric(horizontal: 8)),
                ),
              ),
              IconButton(
                tooltip: l10n.t('history'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ConversationHistoryScreen()),
                ),
                icon: const Icon(Icons.history_rounded),
              ),
            ],
          ),
        ),

        if (_voiceError != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: NoticeBanner(
              title: 'Voice Input Notice',
              message: _voiceError!,
              icon: Icons.mic_off_rounded,
              accentColor: AppTheme.harvestGold,
              backgroundColor: AppTheme.softAmber,
            ),
          ),

        // Chat Feed
        Expanded(
          child: _messages.isEmpty
              ? ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const SizedBox(height: 12),
                    const Center(
                      child: CircleAvatar(
                        radius: 40,
                        backgroundColor: AppTheme.softMint,
                        child: Icon(Icons.mic_rounded, size: 42, color: AppTheme.primaryGreen),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      l10n.t('tap_mic'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      state.isOnline
                          ? 'Uses real Speech-to-Text, TF-IDF multilingual intent detection, DB retrieval, and Text-to-Speech.'
                          : 'Offline mode uses local bundled agricultural knowledge (cloud AI & live APIs require internet).',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                    ),
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: samples
                          .map(
                            (q) => ActionChip(
                              label: Text(q, style: const TextStyle(fontSize: 12.5)),
                              onPressed: () => _sendQuery(q),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                )
              : ListView.builder(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.all(16),
                  itemCount: _messages.length + (_processing ? 1 : 0),
                  itemBuilder: (ctx, i) {
                    if (i == _messages.length) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            SizedBox(width: 10),
                            Text('Analyzing your question...'),
                          ],
                        ),
                      );
                    }
                    final entry = _messages[i];
                    final isSpeaking = _speakingIndex == i;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // User Bubble
                          Align(
                            alignment: Alignment.centerRight,
                            child: Container(
                              constraints: const BoxConstraints(maxWidth: 460),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              decoration: const BoxDecoration(
                                color: AppTheme.primaryGreen,
                                borderRadius: BorderRadius.only(
                                  topLeft: Radius.circular(16),
                                  topRight: Radius.circular(16),
                                  bottomLeft: Radius.circular(16),
                                  bottomRight: Radius.circular(4),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (entry.inputMode == 'voice') ...[
                                    const Icon(Icons.mic_rounded, color: Colors.white70, size: 15),
                                    const SizedBox(width: 5),
                                  ],
                                  Flexible(
                                    child: Text(
                                      entry.queryText,
                                      style: const TextStyle(color: Colors.white, fontSize: 14.5),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          // Assistant Card
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: [
                                      StatusBadge(
                                        label: entry.intent.replaceAll('_', ' '),
                                        icon: Icons.label_outline_rounded,
                                      ),
                                      StatusBadge(
                                        label: entry.source,
                                        icon: Icons.verified_outlined,
                                        backgroundColor: AppTheme.softSky,
                                        foregroundColor: AppTheme.skyBlue,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    entry.responseText,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      height: 1.48,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: OutlinedButton.icon(
                                      onPressed: () => _toggleSpeak(i, entry),
                                      icon: (isSpeaking && _loadingAudio)
                                          ? const SizedBox(
                                              width: 16,
                                              height: 16,
                                              child: CircularProgressIndicator(strokeWidth: 2),
                                            )
                                          : Icon(
                                              isSpeaking
                                                  ? Icons.stop_rounded
                                                  : Icons.volume_up_rounded,
                                              size: 18,
                                            ),
                                      label: Text(
                                        isSpeaking ? l10n.t('stop_audio') : l10n.t('play_audio'),
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 6,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),

        // Recognized Speech Live Banner
        if (_listening)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: AppTheme.softMint,
            child: Row(
              children: [
                const Icon(Icons.graphic_eq_rounded, color: AppTheme.primaryGreen),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _recognizedPreview.isEmpty ? l10n.t('listening') : _recognizedPreview,
                    style: const TextStyle(
                      color: AppTheme.primaryGreen,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),

        // Composer Bar
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            decoration: const BoxDecoration(
              color: AppTheme.surfaceWhite,
              border: Border(top: BorderSide(color: AppTheme.borderSubtle)),
            ),
            child: Row(
              children: [
                Material(
                  color: _listening ? AppTheme.dangerRed : AppTheme.primaryGreen,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _toggleMic,
                    child: Padding(
                      padding: const EdgeInsets.all(13),
                      child: Icon(
                        _listening ? Icons.stop_rounded : Icons.mic_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _textCtrl,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (v) => _sendQuery(v),
                    decoration: InputDecoration(
                      hintText: l10n.t('ask_question_hint'),
                      filled: true,
                      fillColor: AppTheme.canvas,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _processing ? null : () => _sendQuery(_textCtrl.text),
                  icon: const Icon(Icons.send_rounded),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
