import 'package:flutter/material.dart';
import 'package:vibration/vibration.dart';
import '../services/voice_service.dart';
import 'english_page.dart';
import 'hindi_page.dart';
import 'kannada_page.dart';

class LanguageSelectionPage extends StatefulWidget {
  const LanguageSelectionPage({super.key});

  @override
  State<LanguageSelectionPage> createState() => _LanguageSelectionPageState();
}

class _LanguageSelectionPageState extends State<LanguageSelectionPage>
    with SingleTickerProviderStateMixin {
  final VoiceService voice = VoiceService();
  String _statusText = "🎤 Preparing...";
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _startVoiceFlow();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _startVoiceFlow() async {
    await voice.tts.awaitSpeakCompletion(true);

    await voice.speak(
      "Welcome to VisionMate. Please say your preferred language: English, Hindi, or Kannada.",
      language: "en-IN",
    );

    await Future.delayed(const Duration(milliseconds: 500));

    if (await Vibration.hasVibrator() ?? false) {
      Vibration.vibrate(duration: 150);
    }

    setState(() => _statusText = "🎙 Listening for language...");

    bool available = await voice.initSTT();
    if (available) {
      voice.listen((words) {
        words = words.toLowerCase();
        debugPrint("🎤 Detected: $words");

        if (words.contains('english')) {
          _navigateTo(const EnglishPage(), "English selected.");
        } else if (words.contains('hindi')) {
          _navigateTo(const HindiPage(), "Hindi selected.");
        } else if (words.contains('kannada')) {
          _navigateTo(const KannadaPage(), "Kannada selected.");
        }
      });
    } else {
      await voice.speak(
        "Sorry, I could not access the microphone. Please check permissions.",
        language: "en-IN",
      );
      setState(() => _statusText = "❌ Microphone unavailable");
    }
  }

  Future<void> _navigateTo(Widget page, String message) async {
    voice.stopListening();
    await voice.speak(message);
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: SafeArea(
        child: Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF232526), Color(0xFF414345)],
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
                    fontSize: 32,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5),
              ),
              const SizedBox(height: 10),
              Text(
                "Choose your preferred language",
                style: TextStyle(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: 18,
                    fontStyle: FontStyle.italic),
              ),
              const SizedBox(height: 40),

              // Icons Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: const [
                  LanguageIcon(
                    icon: Icons.language,
                    label: "English",
                    flag: "🇬🇧",
                    color: Color(0xFFB3E5FC), // pastel blue
                    glowColor: Color(0xFF81D4FA),
                  ),
                  LanguageIcon(
                    icon: Icons.translate,
                    label: "Hindi",
                    flag: "🇮🇳",
                    color: Color(0xFFFFE0B2), // pastel orange
                    glowColor: Color(0xFFFFCC80),
                  ),
                  LanguageIcon(
                    icon: Icons.record_voice_over,
                    label: "Kannada",
                    flag: "🇮🇳",
                    color: Color(0xFFC8E6C9), // pastel green
                    glowColor: Color(0xFFA5D6A7),
                  ),
                ],
              ),
              const SizedBox(height: 50),

              // Listening / Status Section
              FadeTransition(
                opacity: _controller,
                child: Text(
                  _statusText,
                  style: const TextStyle(color: Colors.white70, fontSize: 20),
                ),
              ),
              const SizedBox(height: 20),
              ScaleTransition(
                scale: Tween(begin: 0.9, end: 1.1).animate(_controller),
                child: const Icon(Icons.mic, size: 60, color: Colors.white70),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LanguageIcon extends StatelessWidget {
  final IconData icon;
  final String label;
  final String flag;
  final Color color;
  final Color glowColor;

  const LanguageIcon({
    super.key,
    required this.icon,
    required this.label,
    required this.flag,
    required this.color,
    required this.glowColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: glowColor.withOpacity(0.6),
                blurRadius: 15,
                spreadRadius: 2,
              ),
            ],
          ),
          child: CircleAvatar(
            radius: 45,
            backgroundColor: color.withOpacity(0.3),
            child: Icon(icon, size: 45, color: glowColor),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          "$flag $label",
          style: const TextStyle(color: Colors.white, fontSize: 18),
        ),
      ],
    );
  }
}
