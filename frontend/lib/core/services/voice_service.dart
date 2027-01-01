import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:speech_to_text/speech_to_text.dart';
import 'web_audio_player.dart';

/// Wraps real Speech-to-Text and Text-to-Speech across Web and Android.
///
/// On Web, TTS prefers the backend `/api/assistant/tts` MP3 endpoint so Tamil/Hindi
/// always speak clearly even when the browser/OS has no local `ta-IN`/`hi-IN` voice.
class VoiceService {
  final SpeechToText _stt = SpeechToText();
  final FlutterTts _tts = FlutterTts();
  final WebAudioPlayer _webAudio = WebAudioPlayer();

  bool _sttInitialized = false;
  bool _ttsHandlersBound = false;

  void Function(String message)? _activeSttError;
  void Function()? _activeSttDone;
  void Function()? _activeTtsComplete;
  void Function(String message)? _activeTtsError;

  bool get isListening => _stt.isListening;

  /// Returns BCP-47 hyphen tags on Web (required by Web Speech API)
  /// and underscore tags on mobile platforms.
  String localeForLanguage(String lang, {bool forWeb = kIsWeb}) {
    final sep = forWeb ? '-' : '_';
    switch (lang) {
      case 'ta':
        return 'ta${sep}IN';
      case 'hi':
        return 'hi${sep}IN';
      default:
        return 'en${sep}IN';
    }
  }

  String ttsCodeForLanguage(String lang) {
    switch (lang) {
      case 'ta':
        return 'ta-IN';
      case 'hi':
        return 'hi-IN';
      default:
        return 'en-IN';
    }
  }

  /// Convert Flutter TTS rate (0.25-0.80, default 0.48) to HTML5 playbackRate (~0.85-1.35).
  double webPlaybackRateFromTtsRate(double ttsRate) {
    final mapped = 1.0 + ((ttsRate - 0.48) * 1.4);
    return mapped.clamp(0.75, 1.5);
  }

  Future<bool> ensureSttReady({Function(String)? onError}) async {
    _activeSttError = onError;
    if (_sttInitialized) return true;
    try {
      final available = await _stt.initialize(
        onError: (err) {
          final msg = err.errorMsg;
          if (msg == 'no-speech') {
            _activeSttError?.call(
              'No speech detected. Tap the mic and speak clearly in your selected language.',
            );
          } else if (msg == 'not-allowed' || msg == 'service-not-allowed') {
            _activeSttError?.call(
              'Microphone permission was denied. Please allow mic access in browser settings or use text input.',
            );
          } else if (msg == 'language-not-supported') {
            _activeSttError?.call(
              'Speech recognition for this language is not supported in this browser. Try Chrome or type your question.',
            );
          } else {
            _activeSttError?.call(msg);
          }
        },
        onStatus: (status) {
          if (status == 'done' || status == 'notListening' || status == 'doneNoResult') {
            _activeSttDone?.call();
          }
        },
      );
      _sttInitialized = available;
      if (!available) {
        onError?.call(
          'Speech recognition is unavailable on this device/browser or microphone permission was denied. Please use text input.',
        );
      }
      return available;
    } catch (e) {
      onError?.call('Microphone initialization failed: $e');
      return false;
    }
  }

  Future<String> _resolveMobileLocale(String lang) async {
    final fallback = localeForLanguage(lang, forWeb: false);
    if (kIsWeb) return localeForLanguage(lang, forWeb: true);
    try {
      final locales = await _stt.locales();
      final exact = locales.where(
        (l) => l.localeId.toLowerCase() == fallback.toLowerCase(),
      );
      if (exact.isNotEmpty) return exact.first.localeId;

      final prefix = locales.where(
        (l) => l.localeId.toLowerCase().startsWith('${lang.toLowerCase()}_') ||
            l.localeId.toLowerCase().startsWith('${lang.toLowerCase()}-'),
      );
      if (prefix.isNotEmpty) return prefix.first.localeId;
    } catch (_) {}
    return fallback;
  }

  Future<bool> startListening({
    required String lang,
    required void Function(String recognizedText, bool isFinal) onResult,
    required void Function(String message) onError,
    void Function()? onDone,
  }) async {
    _activeSttError = onError;
    _activeSttDone = onDone;

    final ready = await ensureSttReady(onError: onError);
    if (!ready) return false;
    try {
      await stopSpeaking();
      final resolvedLocale = await _resolveMobileLocale(lang);
      await _stt.listen(
        onResult: (res) => onResult(res.recognizedWords, res.finalResult),
        listenOptions: SpeechListenOptions(
          localeId: resolvedLocale,
          listenMode: ListenMode.confirmation,
          cancelOnError: true,
          partialResults: true,
          pauseFor: const Duration(seconds: 3),
          listenFor: const Duration(seconds: 30),
        ),
      );
      return true;
    } catch (e) {
      onError('Could not start voice capture: $e');
      return false;
    }
  }

  Future<void> stopListening() async {
    _activeSttDone = null;
    try {
      if (_stt.isListening) await _stt.stop();
    } catch (e) {
      debugPrint('STT stop error: $e');
    }
  }

  void _bindTtsHandlers() {
    if (_ttsHandlersBound) return;
    _ttsHandlersBound = true;
    _tts.setCompletionHandler(() => _activeTtsComplete?.call());
    _tts.setCancelHandler(() => _activeTtsComplete?.call());
    _tts.setErrorHandler((msg) {
      _activeTtsError?.call('Speech playback error: $msg');
      _activeTtsComplete?.call();
    });
  }

  Future<void> speak(
    String text, {
    required String lang,
    double rate = 0.48,
    String? apiBaseUrl,
    bool isOnline = false,
    void Function()? onComplete,
    void Function(String message)? onError,
  }) async {
    await stopSpeaking();
    _activeTtsComplete = onComplete;
    _activeTtsError = onError;

    // On Web, prefer backend gTTS MP3 audio so Tamil/Hindi always work reliably.
    if (kIsWeb &&
        _webAudio.isSupported &&
        isOnline &&
        apiBaseUrl != null &&
        apiBaseUrl.isNotEmpty) {
      final cleanBase = apiBaseUrl.endsWith('/')
          ? apiBaseUrl.substring(0, apiBaseUrl.length - 1)
          : apiBaseUrl;
      try {
        final resp = await http
            .post(
              Uri.parse('$cleanBase/api/assistant/tts'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({'text': text, 'language': lang}),
            )
            .timeout(const Duration(seconds: 20));
        if (resp.statusCode == 200 && resp.bodyBytes.isNotEmpty) {
          final played = await _webAudio.playMp3(
            resp.bodyBytes,
            playbackRate: webPlaybackRateFromTtsRate(rate),
            onComplete: () => _activeTtsComplete?.call(),
            onError: (msg) {
              _activeTtsError?.call(msg);
              _activeTtsComplete?.call();
            },
          );
          if (played) return;
        }
      } catch (e) {
        debugPrint('Server TTS failed, falling back to device TTS: $e');
      }
    }

    // Fallback: device/browser SpeechSynthesis (Android native TTS, or Web offline)
    try {
      _bindTtsHandlers();
      final targetCode = ttsCodeForLanguage(lang);
      bool foundMatchingVoice = false;

      try {
        final voices = await _tts.getVoices;
        if (voices is List) {
          for (final item in voices) {
            if (item is Map) {
              final vLocale = (item['locale'] ?? '').toString().toLowerCase();
              final vName = (item['name'] ?? '').toString();
              if (vLocale.startsWith(lang.toLowerCase()) && vName.isNotEmpty) {
                await _tts.setVoice({
                  'name': vName,
                  'locale': (item['locale'] ?? '').toString(),
                });
                foundMatchingVoice = true;
                break;
              }
            }
          }
        }
      } catch (_) {}

      if (kIsWeb && !foundMatchingVoice && lang != 'en') {
        onError?.call(
          'No ${lang == 'ta' ? 'Tamil' : 'Hindi'} voice is installed in this browser for offline playback. Connect to the internet for server-powered audio.',
        );
        onComplete?.call();
        return;
      }

      await _tts.setLanguage(targetCode);
      await _tts.setSpeechRate(rate);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      await _tts.speak(text);
    } catch (e) {
      debugPrint('TTS speak error: $e');
      onError?.call('Could not play audio: $e');
      onComplete?.call();
    }
  }

  Future<void> stopSpeaking() async {
    _activeTtsComplete = null;
    _activeTtsError = null;
    _webAudio.stop();
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
