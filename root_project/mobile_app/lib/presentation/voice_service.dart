import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';

class VoiceService {
  final stt.SpeechToText _speech = stt.SpeechToText();
  final FlutterTts _tts = FlutterTts();
  bool _isListening = false;
  String _lastWords = '';

  Future<void> init() async {
    await _tts.setLanguage('ru-RU');
    await _tts.setSpeechRate(0.5);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
  }

  Future<void> startListening({required Function(String) onTemporaryResult, required Function(String) onFinalResult}) async {
    bool available = await _speech.initialize(
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          _isListening = false;
        }
      },
    );

    if (available) {
      _isListening = true;
      _speech.listen(
        localeId: 'ru_RU',
        partialResults: true,
        //listenFor: Duration(seconds: 30),
        //pauseFor: Duration(seconds: 5),
        onResult: (result) {
          _lastWords = result.recognizedWords;

          onTemporaryResult(_lastWords);

          if (result.finalResult) {
            onFinalResult(_lastWords);
          }
        },
      );
    }
  }

  void stopListening() {
    _speech.stop();
    _isListening = false;
  }

  Future<void> speak(String text) async {
    final cleanText = text.replaceAll(RegExp(r'[^а-яА-Яa-zA-Z0-9\s.,!?]'), '');
    await _tts.speak(cleanText);
  }

  bool get isListening => _isListening;
}