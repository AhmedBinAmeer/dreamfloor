import 'package:speech_to_text/speech_to_text.dart';

/// Turns speech into text using the phone's speech recogniser.
class SpeechService {
  final _speech = SpeechToText();
  void Function()? _onDone;

  /// Listens for one sentence. False if the microphone or a recogniser is not
  /// available. [onDone] is called when listening has ended.
  Future<bool> listen({
    required void Function(String words) onWords,
    required void Function() onDone,
  }) async {
    _onDone = onDone;
    try {
      // The first call asks the user for the microphone.
      final available = await _speech.initialize(
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') _onDone?.call();
        },
        onError: (_) => _onDone?.call(),
      );
      if (!available) return false;
      await _speech.listen(
        onResult: (result) => onWords(result.recognizedWords),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> stop() async {
    _onDone = null;
    try {
      await _speech.cancel();
    } catch (_) {
      // Nothing was listening.
    }
  }
}
