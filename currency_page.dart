import 'dart:io';
import 'dart:convert';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../services/voice_service.dart';

class CurrencyPage extends StatefulWidget {
  final VoiceService voice;
  final VoidCallback onComplete;
  final String language;

  const CurrencyPage({
    super.key,
    required this.voice,
    required this.onComplete,
    required this.language,
  });

  @override
  State<CurrencyPage> createState() => _CurrencyPageState();
}

class _CurrencyPageState extends State<CurrencyPage> {
  CameraController? _camera;
  Interpreter? _interpreter;
  List<String> _labels = [];

  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _speechReady = false;
  bool _isListening = false;
  bool _busy = false;
  bool _modelReady = false;

  static const int inputSize = 224;
  static const double confidenceThreshold = 0.20;

  // --------------------------------------------------
  @override
  void initState() {
    super.initState();
    _initSpeech();
    _initialize();
  }

  @override
  void dispose() {
    _camera?.dispose();
    _interpreter?.close();
    _speech.stop();
    super.dispose();
  }

  // --------------------------------------------------
  Future<void> _initSpeech() async {
    _speechReady = await _speech.initialize(
      onStatus: (status) => debugPrint("STT status: $status"),
      onError: (err) => debugPrint("STT error: $err"),
    );
  }

  // --------------------------------------------------
  Future<void> _initialize() async {
    await _initCamera();
    await _loadModel();

    await widget.voice.speak(
      _msg("place_currency"),
      language: widget.language,
    );

    Future.delayed(const Duration(seconds: 5), () async {
      if (_speechReady) {
        await widget.voice.speak(
          _msg("say_capture"),
          language: widget.language,
        );
        _startListening();
      }
    });
  }

  // --------------------------------------------------
  Future<void> _initCamera() async {
    final cameras = await availableCameras();
    final backCamera =
        cameras.firstWhere((c) => c.lensDirection == CameraLensDirection.back);

    _camera = CameraController(
      backCamera,
      ResolutionPreset.high,
      enableAudio: false,
    );

    await _camera!.initialize();
    setState(() {});
  }

  // --------------------------------------------------
  Future<void> _loadModel() async {
    final options = InterpreterOptions()..threads = 4;

    _interpreter = await Interpreter.fromAsset(
      'assets/models/currency_model.tflite',
      options: options,
    );

    final labelStr =
        await rootBundle.loadString('assets/models/labels.json');
    final Map<String, dynamic> map = jsonDecode(labelStr);
    _labels = List.generate(map.length, (i) => map[i.toString()]);

    _modelReady = true;
  }

  // --------------------------------------------------
  void _startListening() {
    if (!_speechReady || _isListening) return;
    _isListening = true;

    _speech.listen(
      localeId: widget.language,
      onResult: (val) async {
        final spoken = val.recognizedWords.toLowerCase();

        if (spoken.contains('capture') ||
            spoken.contains('कैप्चर') ||
            spoken.contains('ಕ್ಯಾಪ್ಚರ್')) {
          _speech.stop();
          _isListening = false;
          await _captureAndDetect();
        }
      },
    );
  }

  // --------------------------------------------------
  Future<void> _captureAndDetect() async {
    if (_busy || !_modelReady || _camera == null) return;
    _busy = true;

    try {
      await widget.voice.speak(
        _msg("capturing"),
        language: widget.language,
      );

      final file = await _camera!.takePicture();
      final result = await _predict(File(file.path));

      await widget.voice.speak(
        result == "UNKNOWN"
            ? _msg("unknown")
            : "${_msg("detected")} $result",
        language: widget.language,
      );

      if (result != "UNKNOWN") {
        widget.onComplete();
      } else {
        _restartFlow();
      }
    } catch (e) {
      debugPrint("Detection error: $e");
      _restartFlow();
    }

    _busy = false;
  }

  // --------------------------------------------------
  void _restartFlow() {
    Future.delayed(const Duration(seconds: 3), () async {
      await widget.voice.speak(
        _msg("say_capture"),
        language: widget.language,
      );
      _startListening();
    });
  }

  // --------------------------------------------------
  Future<String> _predict(File file) async {
    final bytes = await file.readAsBytes();
    img.Image? image = img.decodeImage(bytes);
    if (image == null) return "UNKNOWN";

    image = img.bakeOrientation(image);
    image = img.copyResize(image, width: inputSize, height: inputSize);

    final input = List.generate(
      1,
      (_) => List.generate(
        inputSize,
        (y) => List.generate(
          inputSize,
          (x) {
            final p = image!.getPixel(x, y);
            return [
              (p.r / 127.5) - 1.0,
              (p.g / 127.5) - 1.0,
              (p.b / 127.5) - 1.0,
            ];
          },
        ),
      ),
    );

    final output =
        List.generate(1, (_) => List.filled(_labels.length, 0.0));

    _interpreter!.run(input, output);

    int best = 0;
    double conf = output[0][0];

    for (int i = 1; i < output[0].length; i++) {
      if (output[0][i] > conf) {
        conf = output[0][i];
        best = i;
      }
    }

    if (conf < confidenceThreshold) return "UNKNOWN";
    return _labels[best];
  }

  // --------------------------------------------------
  String _msg(String key) {
    const map = {
      "place_currency": {
        "en-IN": "Please place the currency note in front of the camera.",
        "hi-IN": "कृपया नोट को कैमरे के सामने रखें।",
        "kn-IN": "ದಯವಿಟ್ಟು ನೋಟನ್ನು ಕ್ಯಾಮೆರಾ ಮುಂದೆ ಇರಿಸಿ."
      },
      "say_capture": {
        "en-IN": "After five seconds, say capture.",
        "hi-IN": "पाँच सेकंड बाद कैप्चर बोलिए।",
        "kn-IN": "ಐದು ಸೆಕೆಂಡ್ ನಂತರ ಕ್ಯಾಪ್ಚರ್ ಎಂದು ಹೇಳಿ."
      },
      "capturing": {
        "en-IN": "Capturing image now.",
        "hi-IN": "चित्र लिया जा रहा है।",
        "kn-IN": "ಚಿತ್ರವನ್ನು ಸೆರೆಹಿಡಿಯಲಾಗುತ್ತಿದೆ."
      },
      "detected": {
        "en-IN": "Detected",
        "hi-IN": "पहचाना गया",
        "kn-IN": "ಗುರುತಿಸಲಾಗಿದೆ"
      },
      "unknown": {
        "en-IN": "Unable to recognize currency. Try again.",
        "hi-IN": "मुद्रा पहचानी नहीं जा सकी। फिर प्रयास करें।",
        "kn-IN": "ನೋಟು ಗುರುತಿಸಲಾಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ."
      }
    };
    return map[key]?[widget.language] ?? "";
  }

  // --------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: _camera == null || !_camera!.value.isInitialized
          ? const Center(child: CircularProgressIndicator(color: Colors.white))
          : CameraPreview(_camera!),
    );
  }
}
