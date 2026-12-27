import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Wraps real Speech-to-Text and Text-to-Speech with graceful permission/platform handling.
class VoiceService {
  final SpeechToText _stt = SpeechToText();
  final FlutterTts _tts = FlutterTts();

  bool _sttInitialized = false;
  bool get isListening => _stt.isListening;

  String localeForLanguage(String lang) {
    switch (lang) {
      case 'ta':
        return 'ta_IN';
      case 'hi':
        return 'hi_IN';
      default:
        return 'en_IN';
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

  Future<bool> ensureSttReady({Function(String)? onError}) async {
    if (_sttInitialized) return true;
    try {
      final available = await _stt.initialize(
        onError: (err) => onError?.call(err.errorMsg),
      );
      _sttInitialized = available;
      if (!available) {
        onError?.call(
          'Speech recognition is unavailable on this device or microphone permission was denied. Please use text input.',
        );
      }
      return available;
    } catch (e) {
      onError?.call('Microphone initialization failed: $e');
      return false;
    }
  }

  Future<bool> startListening({
    required String lang,
    required void Function(String recognizedText, bool isFinal) onResult,
    required void Function(String message) onError,
  }) async {
    final ready = await ensureSttReady(onError: onError);
    if (!ready) return false;
    try {
      await _tts.stop();
      await _stt.listen(
        onResult: (res) => onResult(res.recognizedWords, res.finalResult),
        listenOptions: SpeechListenOptions(
          localeId: localeForLanguage(lang),
          listenMode: ListenMode.confirmation,
          cancelOnError: true,
          partialResults: true,
        ),
      );
      return true;
    } catch (e) {
      onError('Could not start voice capture: $e');
      return false;
    }
  }

  Future<void> stopListening() async {
    try {
      if (_stt.isListening) await _stt.stop();
    } catch (e) {
      debugPrint('STT stop error: $e');
    }
  }

  Future<void> speak(String text, {required String lang, double rate = 0.48}) async {
    try {
      await _tts.stop();
      await _tts.setLanguage(ttsCodeForLanguage(lang));
      await _tts.setSpeechRate(rate);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      await _tts.speak(text);
    } catch (e) {
      debugPrint('TTS speak error: $e');
    }
  }

  Future<void> stopSpeaking() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
