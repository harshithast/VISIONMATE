import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/voice_service.dart';
import 'battery_page.dart';
import 'time_page.dart';
import 'location_page.dart';
import 'currency_page.dart';
import 'product_page.dart';
import 'help_page.dart';

class HindiPage extends StatefulWidget {
  const HindiPage({Key? key}) : super(key: key);

  @override
  State<HindiPage> createState() => _HindiPageState();
}

class _HindiPageState extends State<HindiPage>
    with SingleTickerProviderStateMixin {
  final VoiceService voice = VoiceService();
  Timer? _timeoutTimer;
  final String langCode = 'hi-IN';
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _playIntroAndListen();
  }

  Future<void> _playIntroAndListen() async {
    await voice.tts.awaitSpeakCompletion(true);

    await voice.speak(
      "VisionMate में आपका स्वागत है। आप कह सकते हैं करेंसी, प्रोडक्ट, बैटरी, समय, लोकेशन, मदद या एग्जिट।",
      language: langCode,
    );

    await Future.delayed(const Duration(milliseconds: 500));
    _startListening();
  }

  void _startListening() async {
    voice.stopListening();
    voice.resetListening();

    bool available = await voice.initSTT();
    if (available) {
      _startTimeout();
      voice.listen((result) async {
        if (result.isNotEmpty) {
          _timeoutTimer?.cancel();
          await _handleCommand(result);
        }
      }, locale: langCode);
    } else {
      await voice.speak("माइक उपलब्ध नहीं है। कृपया अनुमति जांचें।", language: langCode);
    }
  }

  void _startTimeout() {
    _timeoutTimer?.cancel();
    _timeoutTimer = Timer(const Duration(seconds: 30), () async {
      SystemSound.play(SystemSoundType.alert);
      await voice.speak("कृपया एक कमांड बोलें।", language: langCode);
      _resumeListening();
    });
  }

  Future<void> _resumeListening() async {
    await Future.delayed(const Duration(milliseconds: 500));
    _startListening();
  }

  Future<void> _handleCommand(String command) async {
    command = command.toLowerCase().trim();
    _timeoutTimer?.cancel();

    if (command.contains('करेंसी')) {
      await voice.speak("करेंसी पहचान खोली जा रही है।", language: langCode);
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CurrencyPage(
            voice: voice,
            onComplete: _resumeListening,
            language: langCode,
          ),
        ),
      );
    } else if (command.contains('प्रोडक्ट')) {
      await voice.speak("प्रोडक्ट स्कैनर खोला जा रहा है।", language: langCode);
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ProductPage(
            voice: voice,
            onComplete: _resumeListening,
            language: langCode,
          ),
        ),
      );
    } else if (command.contains('बैटरी')) {
      await voice.speak("बैटरी स्थिति बता रहा हूँ।", language: langCode);
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => BatteryPage(
            voice: voice,
            onComplete: _resumeListening,
            language: langCode,
          ),
        ),
      );
    } else if (command.contains('समय')) {
      await voice.speak("समय बता रहा हूँ।", language: langCode);
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TimePage(
            voice: voice,
            onComplete: _resumeListening,
            language: langCode,
          ),
        ),
      );
    } else if (command.contains('लोकेशन')) {
      await voice.speak("आपका स्थान प्राप्त किया जा रहा है।", language: langCode);
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LocationPage(
            voice: voice,
            onComplete: _resumeListening,
            language: langCode,
          ),
        ),
      );
    } else if (command.contains('मदद')) {
      await voice.speak("मदद विकल्प खोल रहा हूँ।", language: langCode);
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => HelpPage(
            onComplete: _resumeListening,
            languageCode: 'en-IN',
          ),
        ),
      );
    } else if (command.contains('एग्जिट') ||
        command.contains('बंद')) {
      await voice.speak("VisionMate बंद हो रहा है। अलविदा।", language: langCode);
      await Future.delayed(const Duration(seconds: 1));
      Navigator.pop(context);
    } else {
      await voice.speak("माफ़ कीजिए, समझ नहीं पाया।", language: langCode);
      _resumeListening();
    }
  }

  void _onTapCommand(String command) {
    _timeoutTimer?.cancel();
    _handleCommand(command);
  }

  @override
  void dispose() {
    _timeoutTimer?.cancel();
    _controller.dispose();
    voice.stopListening();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFDFDFD),
      appBar: AppBar(
        title: const Text("VisionMate - हिंदी"),
        backgroundColor: const Color(0xFF81D4FA),
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFE3F2FD), Color(0xFFFCE4EC)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          children: [
            const SizedBox(height: 20),
            FadeTransition(
              opacity: _controller,
              child: const Text(
                "🎙 कमांड सुन रहा हूँ...",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF37474F),
                ),
              ),
            ),
            const SizedBox(height: 20),

            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                padding: const EdgeInsets.all(16),
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                children: [
                  _FeatureCard(
                    icon: Icons.currency_rupee,
                    label: "करेंसी",
                    color: const Color(0xFFB3E5FC),
                    glowColor: const Color(0xFF81D4FA),
                    onTap: () => _onTapCommand("करेंसी"),
                  ),
                  _FeatureCard(
                    icon: Icons.shopping_bag,
                    label: "प्रोडक्ट",
                    color: const Color(0xFFFFE0B2),
                    glowColor: const Color(0xFFFFCC80),
                    onTap: () => _onTapCommand("प्रोडक्ट"),
                  ),
                  _FeatureCard(
                    icon: Icons.battery_full,
                    label: "बैटरी",
                    color: const Color(0xFFC8E6C9),
                    glowColor: const Color(0xFFA5D6A7),
                    onTap: () => _onTapCommand("बैटरी"),
                  ),
                  _FeatureCard(
                    icon: Icons.access_time,
                    label: "समय",
                    color: const Color(0xFFDCEDC8),
                    glowColor: const Color(0xFF9CCC65),
                    onTap: () => _onTapCommand("समय"),
                  ),
                  _FeatureCard(
                    icon: Icons.location_on,
                    label: "लोकेशन",
                    color: const Color(0xFFD1C4E9),
                    glowColor: const Color(0xFFB39DDB),
                    onTap: () => _onTapCommand("लोकेशन"),
                  ),
                  _FeatureCard(
                    icon: Icons.help,
                    label: "मदद",
                    color: const Color(0xFFFFCCBC),
                    glowColor: const Color(0xFFFFAB91),
                    onTap: () => _onTapCommand("मदद"),
                  ),
                  _FeatureCard(
                    icon: Icons.exit_to_app,
                    label: "एग्जिट",
                    color: const Color(0xFFEF9A9A),
                    glowColor: const Color(0xFFE57373),
                    onTap: () => _onTapCommand("एग्जिट"),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 15),
            ScaleTransition(
              scale: Tween(begin: 0.9, end: 1.1).animate(
                CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
              ),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.blueAccent.withOpacity(0.3),
                      blurRadius: 20,
                      spreadRadius: 3,
                    ),
                  ],
                ),
                child: const Icon(Icons.mic, size: 55, color: Colors.blueAccent),
              ),
            ),
            const SizedBox(height: 25),
          ],
        ),
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color glowColor;
  final VoidCallback onTap;

  const _FeatureCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.glowColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        decoration: BoxDecoration(
          color: color.withOpacity(0.4),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: glowColor.withOpacity(0.5),
              blurRadius: 15,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 50, color: glowColor),
              const SizedBox(height: 10),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}