import 'package:flutter/material.dart';
import 'package:battery_plus/battery_plus.dart';
import '../services/voice_service.dart';

class BatteryPage extends StatefulWidget {
  final VoiceService voice;
  final VoidCallback onComplete;
  final String language;

  const BatteryPage({
    Key? key,
    required this.voice,
    required this.onComplete,
    required this.language,
  }) : super(key: key);

  @override
  State<BatteryPage> createState() => _BatteryPageState();
}

class _BatteryPageState extends State<BatteryPage> {
  final Battery _battery = Battery();
  int _batteryLevel = 0;

  @override
  void initState() {
    super.initState();
    _checkBattery();
  }

  Future<void> _checkBattery() async {
    final level = await _battery.batteryLevel;
    setState(() => _batteryLevel = level);

    String message;
    switch (widget.language) {
      case 'hi-IN':
        message = "बैटरी स्तर $_batteryLevel प्रतिशत है।";
        break;
      case 'kn-IN':
        message = "ಬ್ಯಾಟರಿ ಮಟ್ಟ $_batteryLevel ಪ್ರತಿಶತವಾಗಿದೆ.";
        break;
      default:
        message = "Battery is at $_batteryLevel percent.";
    }

    await widget.voice.speak(message, language: widget.language);

    // Return to previous page
    widget.onComplete();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text({
          'hi-IN': 'बैटरी स्थिति',
          'kn-IN': 'ಬ್ಯಾಟರಿ ಸ್ಥಿತಿ',
          'en-IN': 'Battery Status'
        }[widget.language]!),
      ),
      body: Center(
        child: Text(
          {
            'hi-IN': "बैटरी: $_batteryLevel%",
            'kn-IN': "ಬ್ಯಾಟರಿ: $_batteryLevel%",
            'en-IN': "Battery: $_batteryLevel%"
          }[widget.language]!,
          style: const TextStyle(fontSize: 30),
        ),
      ),
    );
  }
}
