import 'dart:typed_data';

/// Non-web stub for server-synthesized MP3 playback.
class WebAudioPlayer {
  bool get isSupported => false;

  Future<bool> playMp3(
    Uint8List bytes, {
    double playbackRate = 1.0,
    void Function()? onComplete,
    void Function(String message)? onError,
  }) async {
    return false;
  }

  void stop() {}
}
