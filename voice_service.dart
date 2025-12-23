import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

enum TtsState { playing, stopped, paused }

class VoiceService {
  // TTS
  final FlutterTts tts = FlutterTts();
  TtsState ttsState = TtsState.stopped;

  // STT
  final SpeechToText _speech = SpeechToText();
  bool _isListening = false;

  // Current language for TTS/STT
  String currentLocale = 'en-IN';

  VoiceService() {
    _initTTS();
  }

  // -------------------------
  // TTS Initialization
  // -------------------------
  void _initTTS() {
    tts.setStartHandler(() => ttsState = TtsState.playing);
    tts.setCompletionHandler(() => ttsState = TtsState.stopped);
    tts.setErrorHandler((msg) {
      ttsState = TtsState.stopped;
      print("TTS Error: $msg");
    });

    tts.setSpeechRate(0.45);
    tts.setPitch(1.0);
  }

  Future<void> speak(String text, {String? language}) async {
    if (language != null) currentLocale = language;
    await tts.setLanguage(currentLocale);
    await tts.awaitSpeakCompletion(true);
    await tts.speak(text);
  }

  Future<void> stopSpeaking() async {
    await tts.stop();
  }

  void setLocale(String locale) => currentLocale = locale;

  // -------------------------
  // STT Initialization
  // -------------------------
  Future<bool> initSTT() async {
    return await _speech.initialize(
      onStatus: (status) => print("STT Status: $status"),
      onError: (errorNotification) => print("STT Error: $errorNotification"),
    );
  }

  void listen(Function(String) onResult, {String? locale}) {
    if (_isListening) return;

    final useLocale = locale ?? currentLocale;

    _speech.listen(
      onResult: (result) {
        if (result.recognizedWords.isNotEmpty) {
          onResult(result.recognizedWords.toLowerCase());
        }
      },
      listenFor: const Duration(seconds: 15),
      pauseFor: const Duration(seconds: 3),
      partialResults: false,
      localeId: useLocale,
      onSoundLevelChange: (level) {},
      cancelOnError: true,
    );

    _isListening = true;
  }

  void stopListening() {
    if (_isListening) {
      _speech.stop();
      _isListening = false;
    }
  }

  void resetListening() {
    _isListening = false;
  }

  bool get isListening => _isListening;
}
