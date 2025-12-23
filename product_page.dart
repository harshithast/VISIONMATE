import 'dart:async';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../services/voice_service.dart';

class ProductPage extends StatefulWidget {
  final VoiceService voice;
  final VoidCallback onComplete;
  final String language;

  const ProductPage({
    Key? key,
    required this.voice,
    required this.onComplete,
    required this.language,
  }) : super(key: key);

  @override
  State<ProductPage> createState() => _ProductPageState();
}

class _ProductPageState extends State<ProductPage> {
  CameraController? _cameraController;
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _speechReady = false;
  bool _isListening = false;
  bool _isReading = false;

  final List<String> importantKeywords = [
    "expiry",
    "best before",
    "ingredients",
    "manufactured",
    "batch",
    "price",
    "₹",
    "weight",
    "ml",
    "g"
  ];

  @override
  void initState() {
    super.initState();
    _initSpeech();
    _initializeCamera();
  }

  Future<void> _initSpeech() async {
    _speechReady = await _speech.initialize(
      onStatus: (status) => debugPrint("STT status: $status"),
      onError: (err) => debugPrint("STT error: $err"),
    );
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        await _speak("Camera not available.");
        return;
      }

      _cameraController = CameraController(
        cameras.first,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await _cameraController!.initialize();
      if (!mounted) return;
      setState(() {});

      await _speak(_getMessage("place_product"));

      Future.delayed(const Duration(seconds: 5), () async {
        if (_speechReady) {
          await _speak(_getMessage("say_capture"));
          _startListening();
        }
      });
    } catch (e) {
      debugPrint("Camera error: $e");
      await _speak(_getMessage("camera_fail"));
    }
  }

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
          await _captureAndRead();
        }
      },
    );
  }

  Future<void> _captureAndRead() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) return;

    try {
      await _speak(_getMessage("capturing"));

      final image = await _cameraController!.takePicture();
      if (image.path.isEmpty) {
        await _speak(_getMessage("capture_fail"));
        return;
      }

      final inputImage = InputImage.fromFilePath(image.path);
      final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
      RecognizedText recognizedText;

      try {
        recognizedText = await textRecognizer.processImage(inputImage);
      } finally {
        textRecognizer.close();
      }

      if (recognizedText.text.trim().isEmpty) {
        await _speak(_getMessage("no_text_found"));
        return;
      }

      _isReading = true;
      setState(() {});

      await _speak(_getMessage("reading_start"));

      // Filter important lines
      List<String> importantLines = [];

      for (final block in recognizedText.blocks) {
        for (final line in block.lines) {
          final textLower = line.text.toLowerCase();
          // If the line contains important keywords or seems like product name (first line)
          if (importantKeywords.any((kw) => textLower.contains(kw)) ||
              importantLines.isEmpty) {
            importantLines.add(line.text);
          }
        }
      }

      // Speak the filtered important lines
      for (final line in importantLines) {
        try {
          await _speak(line);
        } catch (e) {
          debugPrint("TTS failed for line: $line -> $e");
        }
      }

      _isReading = false;
      setState(() {});
      await _speak(_getMessage("reading_complete"));

      await Future.delayed(const Duration(seconds: 1));

      if (mounted) {
        widget.onComplete();
        Navigator.of(context).pop();
      }
    } catch (e) {
      debugPrint("Text recognition error: $e");
      await _speak(_getMessage("reading_error"));
    }
  }

  Future<void> _speak(String text) async {
    await widget.voice.speak(text, language: widget.language);
  }

  String _getMessage(String key) {
    final messages = {
      "place_product": {
        'en-IN': "Please place the product label in front of the camera.",
        'hi-IN': "कृपया उत्पाद का लेबल कैमरे के सामने रखें।",
        'kn-IN': "ದಯವಿಟ್ಟು ಉತ್ಪನ್ನ ಲೇಬಲ್ ಅನ್ನು ಕ್ಯಾಮೆರಾ ಮುಂದೆ ಇರಿಸಿ."
      },
      "say_capture": {
        'en-IN': "After five seconds, say 'Capture'.",
        'hi-IN': "पाँच सेकंड बाद 'कैप्चर' बोलें।",
        'kn-IN': "ಐದು ಸೆಕೆಂಡ್ ನಂತರ 'ಕ್ಯಾಪ್ಚರ್' ಎಂದು ಹೇಳಿ."
      },
      "capturing": {
        'en-IN': "Capturing image now.",
        'hi-IN': "चित्र लिया जा रहा है।",
        'kn-IN': "ಚಿತ್ರವನ್ನು ಸೆರೆಹಿಡಿಯಲಾಗುತ್ತಿದೆ."
      },
      "capture_fail": {
        'en-IN': "Failed to capture image. Try again.",
        'hi-IN': "चित्र लेने में विफल। फिर से प्रयास करें।",
        'kn-IN': "ಚಿತ್ರ ಸೆರೆಹಿಡಿಯಲು ವಿಫಲವಾಗಿದೆ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ."
      },
      "no_text_found": {
        'en-IN': "No readable text found. Try adjusting the camera.",
        'hi-IN': "कोई पाठ नहीं मिला। कैमरा समायोजित करें।",
        'kn-IN': "ಯಾವುದೇ ಪಠ್ಯ ಕಂಡುಬಂದಿಲ್ಲ. ಕ್ಯಾಮೆರಾವನ್ನು ಸರಿಹೊಂದಿಸಿ."
      },
      "reading_start": {
        'en-IN': "The product label says:",
        'hi-IN': "उत्पाद पर लिखा है:",
        'kn-IN': "ಉತ್ಪನ್ನ ಲೇಬಲ್ ನಲ್ಲಿ ಬರೆಯಲಾಗಿದೆ:"
      },
      "reading_complete": {
        'en-IN': "Reading complete.",
        'hi-IN': "पठन पूरा हुआ।",
        'kn-IN': "ಓದುವುದು ಪೂರ್ಣಗೊಂಡಿದೆ."
      },
      "reading_error": {
        'en-IN': "An error occurred while reading product details.",
        'hi-IN': "उत्पाद पढ़ने में त्रुटि हुई।",
        'kn-IN': "ಉತ್ಪನ್ನ ವಿವರಗಳನ್ನು ಓದುತ್ತಿರುವಾಗ ದೋಷ ಸಂಭವಿಸಿದೆ."
      },
      "camera_fail": {
        'en-IN': "Camera initialization failed.",
        'hi-IN': "कैमरा शुरू नहीं हो सका।",
        'kn-IN': "ಕ್ಯಾಮೆರಾ ಆರಂಭಿಸಲು ವಿಫಲವಾಗಿದೆ."
      }
    };
    return messages[key]?[widget.language] ?? "";
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _speech.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text({
          'en-IN': 'Product Scan',
          'hi-IN': 'उत्पाद स्कैन',
          'kn-IN': 'ಉತ್ಪನ್ನ ಸ್ಕ್ಯಾನ್',
        }[widget.language]!),
      ),
      body: _cameraController == null || !_cameraController!.value.isInitialized
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                CameraPreview(_cameraController!),
                if (_isReading)
                  Container(
                    color: Colors.black45,
                    child: const Center(
                      child: Text(
                        "Reading important info...",
                        style: TextStyle(color: Colors.white, fontSize: 20),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
