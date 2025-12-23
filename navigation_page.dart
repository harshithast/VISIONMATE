import 'package:flutter/material.dart';
import '../services/voice_service.dart';
import 'package:url_launcher/url_launcher.dart';

class NavigationPage extends StatefulWidget {
  const NavigationPage({Key? key}) : super(key: key);

  @override
  State<NavigationPage> createState() => _NavigationPageState();
}

class _NavigationPageState extends State<NavigationPage> {
  final VoiceService voice = VoiceService();

  @override
  void initState() {
    super.initState();
    _askDestination();
  }

  Future<void> _askDestination() async {
    await voice.speak(
        "Please say your destination.", language: "en-IN");

    bool available = await voice.initSTT();
    if (available) {
      voice.listen((result) async {
        if (result.isNotEmpty) {
          voice.stopListening();

          // Open Google Maps using URL launcher
          final query = Uri.encodeComponent(result);
          final url = Uri.parse("https://www.google.com/maps/search/?api=1&query=$query");

          if (await canLaunchUrl(url)) {
            await launchUrl(url, mode: LaunchMode.externalApplication);
            await voice.speak("Opening navigation to $result", language: "en-IN");
          } else {
            await voice.speak("Could not open Google Maps. Please try again.", language: "en-IN");
          }
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Navigation")),
      body: const Center(
        child: Icon(Icons.navigation, size: 100, color: Colors.blue),
      ),
    );
  }
}
