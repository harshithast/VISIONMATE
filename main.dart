import 'package:flutter/material.dart';
import 'package:vibration/vibration.dart';
import 'package:visionmate/services/voice_service.dart';
import 'pages/english_page.dart';
import 'pages/hindi_page.dart';
import 'pages/kannada_page.dart';

void main() {
  runApp(const VisionMateApp());
}

class VisionMateApp extends StatelessWidget {
  const VisionMateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VisionMate',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.light,
        primarySwatch:  Colors.blue,
        fontFamily: 'Poppins',
      ),
      home: const LanguageSelectionPage(),
    );
  }
}

class LanguageSelectionPage extends StatefulWidget {
  const LanguageSelectionPage({super.key});

  @override
  State<LanguageSelectionPage> createState() => _LanguageSelectionPageState();
}

class _LanguageSelectionPageState extends State<LanguageSelectionPage>
    with SingleTickerProviderStateMixin {
  final VoiceService _voice = VoiceService();
  bool _listening = false;
  String _statusText = "🎤 Preparing...";
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _initVoice();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _initVoice() async {
    bool available = await _voice.initSTT();
    if (available) {
      await _voice.tts.awaitSpeakCompletion(true);
      await _voice.speak(
        "Welcome to VisionMate. Please say your preferred language: English, Hindi, or Kannada.",
        language: "en-IN",
      );

      if (await Vibration.hasVibrator() ?? false) {
        Vibration.vibrate(duration: 150);
      }

      setState(() => _statusText = "🎙 Listening for your language...");
      _startListening();
    } else {
      await _voice.speak("Microphone not available. Please check permissions.");
      setState(() => _statusText = "❌ Microphone unavailable");
    }
  }

  void _startListening() {
    if (_listening) return;
    _listening = true;
    _voice.listen((result) {
      result = result.toLowerCase();
      debugPrint("🎤 Heard: $result");
      if (result.contains('english')) {
        _navigateTo(const EnglishPage(), "English selected.");
      } else if (result.contains('hindi')) {
        _navigateTo(const HindiPage(), "Hindi selected.");
      } else if (result.contains('kannada')) {
        _navigateTo(const KannadaPage(), "Kannada selected.");
      }
    });
  }

  Future<void> _navigateTo(Widget page, String message) async {
    _voice.stopListening();
    await _voice.speak(message);
    await Future.delayed(const Duration(milliseconds: 400));
    if (mounted) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => page));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFDFDFD),
      body: SafeArea(
        child: Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(0xFFE3F2FD), // pastel blue
                Color(0xFFFCE4EC), // pastel pink
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                "🌐 VisionMate",
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF37474F),
                  letterSpacing: 1.3,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                "Choose your preferred language",
                style: TextStyle(
                  color: Colors.grey.shade700,
                  fontSize: 18,
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(height: 35),

              // Language Cards
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Wrap(
                  spacing: 20,
                  runSpacing: 20,
                  alignment: WrapAlignment.center,
                  children: const [
                    LanguageCard(
                      icon: Icons.language,
                      label: "English",
                      flag: "🇬🇧",
                      color: Color(0xFFB3E5FC),
                      glowColor: Color(0xFF81D4FA),
                    ),
                    LanguageCard(
                      icon: Icons.translate,
                      label: "Hindi",
                      flag: "🇮🇳",
                      color: Color(0xFFFFE0B2),
                      glowColor: Color(0xFFFFCC80),
                    ),
                    LanguageCard(
                      icon: Icons.record_voice_over,
                      label: "Kannada",
                      flag: "🇮🇳",
                      color: Color(0xFFC8E6C9),
                      glowColor: Color(0xFFA5D6A7),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 50),

              // Voice Status
              FadeTransition(
                opacity: _controller,
                child: Text(
                  _statusText,
                  style: const TextStyle(
                    fontSize: 18,
                    color: Color(0xFF37474F),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(height: 30),

              // Mic Animation
              ScaleTransition(
                scale: Tween(begin: 0.9, end: 1.1).animate(CurvedAnimation(
                    parent: _controller, curve: Curves.easeInOut)),
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.blueAccent.withOpacity(0.3),
                        blurRadius: 20,
                        spreadRadius: 3,
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(18),
                  child: const Icon(
                    Icons.mic_rounded,
                    size: 55,
                    color: Colors.blueAccent,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LanguageCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String flag;
  final Color color;
  final Color glowColor;

  const LanguageCard({
    super.key,
    required this.icon,
    required this.label,
    required this.flag,
    required this.color,
    required this.glowColor,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeInOut,
      width: 110,
      height: 130,
      decoration: BoxDecoration(
        color: color.withOpacity(0.4),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: glowColor.withOpacity(0.4),
            blurRadius: 15,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 45, color: glowColor),
          const SizedBox(height: 8),
          Text(
            "$flag $label",
            style: const TextStyle(
              color: Colors.black87,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
