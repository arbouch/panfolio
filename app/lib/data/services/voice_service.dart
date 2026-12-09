import 'package:flutter/widgets.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

String speechLocaleIdFor(Locale locale) {
  switch (locale.languageCode) {
    case 'fr':
      return 'fr-FR';
    case 'ar':
      return 'ar-SA';
    default:
      return 'en-US';
  }
}

String ttsLanguageFor(Locale locale) {
  switch (locale.languageCode) {
    case 'fr':
      return 'fr-FR';
    case 'ar':
      return 'ar-SA';
    default:
      return 'en-US';
  }
}

class VoiceInput {
  final SpeechToText _speech = SpeechToText();
  bool _available = false;

  bool get isAvailable => _available;

  Future<bool> initialize({
    ValueChanged<String>? onStatus,
    ValueChanged<String>? onError,
  }) async {
    try {
      _available = await _speech.initialize(
        onStatus: onStatus,
        onError: onError == null ? null : (error) => onError(error.errorMsg),
      );
    } catch (_) {
      _available = false;
    }
    return _available;
  }

  Future<void> listen({
    required void Function(String text, bool isFinal) onResult,
    bool dictation = false,
    String? localeId,
    Duration listenFor = const Duration(seconds: 30),
    Duration pauseFor = const Duration(seconds: 4),
  }) async {
    if (!_available) return;
    try {
      await _speech.listen(
        onResult: (result) {
          onResult(result.recognizedWords, result.finalResult);
        },
        listenOptions: SpeechListenOptions(
          partialResults: true,
          listenFor: listenFor,
          pauseFor: pauseFor,
          localeId: localeId,
          listenMode: dictation
              ? ListenMode.dictation
              : ListenMode.confirmation,
          cancelOnError: true,
        ),
      );
    } catch (_) {
      // The platform may refuse to listen (permission, no microphone, or a
      // browser that does not implement the Web Speech API). Callers surface
      // a friendly message when isAvailable or the callback is never fired.
    }
  }

  Future<void> stop() async {
    try {
      await _speech.stop();
    } catch (_) {
      // Ignore plugin/platform errors while tearing down.
    }
  }

  Future<void> cancel() async {
    try {
      await _speech.cancel();
    } catch (_) {
      // Ignore plugin/platform errors while tearing down.
    }
  }
}

class VoiceOutput {
  final FlutterTts _tts = FlutterTts();
  bool _ready = false;
  String _language = 'en-US';

  bool get isReady => _ready;

  Future<bool> initialize({String language = 'en-US'}) async {
    _language = language;
    try {
      await _tts.setLanguage(language);
      await _tts.setPitch(1.0);
      await _tts.setSpeechRate(0.5);
      await _tts.awaitSpeakCompletion(true);
      _ready = true;
    } catch (_) {
      _ready = false;
    }
    return _ready;
  }

  Future<bool> ensureLanguage(String language) async {
    if (!_ready) return initialize(language: language);
    if (_language == language) return true;
    try {
      await _tts.setLanguage(language);
      _language = language;
    } catch (_) {
      // Keep the previous voice rather than disabling speech entirely.
    }
    return _ready;
  }

  Future<void> speak(String text) async {
    if (!_ready || text.trim().isEmpty) return;
    try {
      await _tts.stop();
      await _tts.speak(text);
    } catch (_) {
      // Ignore TTS failures; cooking can continue silently.
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {
      // Ignore plugin/platform errors while tearing down.
    }
  }
}
