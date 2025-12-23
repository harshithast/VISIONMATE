import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import '../services/voice_service.dart';

class LocationPage extends StatefulWidget {
  final VoiceService voice;
  final VoidCallback onComplete;
  final String language;

  const LocationPage({
    Key? key,
    required this.voice,
    required this.onComplete,
    required this.language,
  }) : super(key: key);

  @override
  State<LocationPage> createState() => _LocationPageState();
}

class _LocationPageState extends State<LocationPage> {
  String _address = "Fetching location...";

  @override
  void initState() {
    super.initState();
    _getAddress();
  }

  Future<void> _getAddress() async {
    try {
      // Get current position
      Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);

      final double latitude = position.latitude;
      final double longitude = position.longitude;

      // Reverse geocoding using OpenStreetMap Nominatim API
      final url =
          'https://nominatim.openstreetmap.org/reverse?lat=$latitude&lon=$longitude&format=json';
      final response = await http.get(Uri.parse(url), headers: {
        "User-Agent": "VisionMate"
      });

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final displayName = data['display_name'] ?? '$latitude, $longitude';
        setState(() => _address = displayName);

        // Prepare TTS message
        String message;
        switch (widget.language) {
          case 'hi-IN':
            message = "आपका स्थान है: $displayName";
            break;
          case 'kn-IN':
            message = "ನಿಮ್ಮ ಸ್ಥಳ: $displayName";
            break;
          default:
            message = "Your location is: $displayName";
        }

        // Speak the address
        await widget.voice.speak(message, language: widget.language);
      } else {
        setState(() => _address = "Unable to fetch address.");
        await widget.voice.speak(
            widget.language == "hi-IN"
                ? "स्थान प्राप्त नहीं किया जा सका।"
                : widget.language == "kn-IN"
                    ? "ಸ್ಥಳವನ್ನು ಪಡೆಯಲಾಗಲಿಲ್ಲ."
                    : "Unable to fetch location.",
            language: widget.language);
      }
    } catch (e) {
      setState(() => _address = "Error fetching location.");
      await widget.voice.speak(
          widget.language == "hi-IN"
              ? "स्थान प्राप्त करने में त्रुटि।"
              : widget.language == "kn-IN"
                  ? "ಸ್ಥಳ ಪಡೆಯುವಲ್ಲಿ ದೋಷ."
                  : "Error fetching location.",
          language: widget.language);
    }

    // Return to main page
    widget.onComplete();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text({
          'hi-IN': 'स्थान',
          'kn-IN': 'ಸ್ಥಳ',
          'en-IN': 'Location'
        }[widget.language]!),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            _address,
            style: const TextStyle(fontSize: 20),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
