import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/voice_service.dart';

class TimePage extends StatefulWidget {
  final VoiceService voice;
  final VoidCallback onComplete;
  final String language;

  const TimePage({Key? key, required this.voice, required this.onComplete, required this.language}) : super(key: key);

  @override
  State<TimePage> createState() => _TimePageState();
}

class _TimePageState extends State<TimePage> {
  late String _currentTime;

  @override
  void initState() {
    super.initState();
    _showTime();
  }

  Future<void> _showTime() async {
    final now = DateTime.now();
    _currentTime = DateFormat('hh:mm a').format(now);
    setState(() {});

    String message;
    switch (widget.language) {
      case 'hi-IN':
        message = "वर्तमान समय $_currentTime है।";
        break;
      case 'kn-IN':
        message = "ಪ್ರಸ್ತುತ ಸಮಯ $_currentTime.";
        break;
      default:
        message = "Current time is $_currentTime.";
    }

    await widget.voice.speak(message, language: widget.language);

    widget.onComplete();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text({
        'hi-IN': 'समय',
        'kn-IN': 'ಸಮಯ',
        'en-IN': 'Time'
      }[widget.language]!)),
      body: Center(
        child: Text(
          _currentTime,
          style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
