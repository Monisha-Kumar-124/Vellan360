import 'dart:js_interop';
import 'dart:typed_data';
import 'package:web/web.dart' as web;

/// Plays MP3 bytes directly in the browser using HTMLAudioElement + Blob URL.
class WebAudioPlayer {
  web.HTMLAudioElement? _audio;
  String? _objectUrl;

  bool get isSupported => true;

  Future<bool> playMp3(
    Uint8List bytes, {
    double playbackRate = 1.0,
    void Function()? onComplete,
    void Function(String message)? onError,
  }) async {
    stop();
    try {
      final blobParts = <web.BlobPart>[bytes.toJS].toJS;
      final blob = web.Blob(
        blobParts,
        web.BlobPropertyBag(type: 'audio/mpeg'),
      );
      final url = web.URL.createObjectURL(blob);
      _objectUrl = url;

      final audio = web.HTMLAudioElement()
        ..src = url
        ..playbackRate = playbackRate.clamp(0.5, 2.0);
      _audio = audio;

      audio.onended = ((web.Event _) {
        _cleanup();
        onComplete?.call();
      }).toJS;

      audio.onerror = ((web.Event _) {
        _cleanup();
        onError?.call('Browser could not play the synthesized audio.');
      }).toJS;

      await audio.play().toDart;
      return true;
    } catch (e) {
      _cleanup();
      onError?.call('Audio playback failed: $e');
      return false;
    }
  }

  void stop() {
    final audio = _audio;
    if (audio != null) {
      try {
        audio.pause();
        audio.currentTime = 0;
      } catch (_) {}
    }
    _cleanup();
  }

  void _cleanup() {
    final url = _objectUrl;
    _audio = null;
    _objectUrl = null;
    if (url != null) {
      try {
        web.URL.revokeObjectURL(url);
      } catch (_) {}
    }
  }
}
