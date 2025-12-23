import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:flutter_phone_direct_caller/flutter_phone_direct_caller.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/voice_service.dart';

class HelpPage extends StatefulWidget {
  final VoidCallback onComplete;
  final String languageCode; // 'en-IN', 'hi-IN', 'kn-IN'

  const HelpPage({
    Key? key,
    required this.onComplete,
    this.languageCode = 'en-IN',
  }) : super(key: key);

  @override
  State<HelpPage> createState() => _HelpPageState();
}

class _HelpPageState extends State<HelpPage> {
  final VoiceService voice = VoiceService();
  bool _listening = false;

  @override
  void initState() {
    super.initState();
    _requestPermissionsAndStart();
  }

  Future<void> _requestPermissionsAndStart() async {
    Map<Permission, PermissionStatus> statuses = await [
      Permission.contacts,
      Permission.phone,
      Permission.microphone,
    ].request();

    if (statuses[Permission.contacts] != PermissionStatus.granted) {
      await _speakPermissionDenied("contacts");
      Navigator.pop(context);
      return;
    }

    if (statuses[Permission.phone] != PermissionStatus.granted) {
      await _speakPermissionDenied("phone");
      Navigator.pop(context);
      return;
    }

    await _askContactName();
  }

  Future<void> _speakPermissionDenied(String type) async {
    String msg;
    switch (widget.languageCode) {
      case 'hi-IN':
        msg = type == "contacts"
            ? "कृपया संपर्कों की अनुमति सक्षम करें।"
            : "कृपया फ़ोन कॉल की अनुमति सक्षम करें।";
        break;
      case 'kn-IN':
        msg = type == "contacts"
            ? "ದಯವಿಟ್ಟು ಸಂಪರ್ಕಗಳ ಅನುಮತಿ ಸಕ್ರಿಯಗೊಳಿಸಿ."
            : "ದಯವಿಟ್ಟು ಫೋನ್ ಕರೆ ಅನುಮತಿ ಸಕ್ರಿಯಗೊಳಿಸಿ.";
        break;
      default:
        msg = type == "contacts"
            ? "Please enable contacts permission."
            : "Please enable phone call permission.";
    }
    await voice.speak(msg, language: widget.languageCode);
    await openAppSettings();
  }

  Future<void> _askContactName() async {
    String msg;
    switch (widget.languageCode) {
      case 'hi-IN':
        msg = "किससे कॉल करना चाहते हैं?";
        break;
      case 'kn-IN':
        msg = "ನೀವು ಯಾರನ್ನು ಕರೆ ಮಾಡಬೇಕೆಂದು ಬಯಸುತ್ತೀರಿ?";
        break;
      default:
        msg = "Who would you like to call?";
    }

    voice.stopListening();
    _listening = false;

    await voice.tts.awaitSpeakCompletion(true);
    await voice.speak(msg, language: widget.languageCode);
    await Future.delayed(const Duration(milliseconds: 500));
    _startListeningForName();
  }

  void _startListeningForName() async {
    _listening = true;
    await voice.initSTT();

    voice.listen((result) async {
      if (!_listening) return;

      if (result.isNotEmpty) {
        _listening = false;
        voice.stopListening();
        await _handleContactName(result);
      }
    }, locale: widget.languageCode);
  }

  Future<void> _handleContactName(String name) async {
    name = name.toLowerCase();
    List<Contact> contacts =
        await FlutterContacts.getContacts(withProperties: true);

    Contact? matchedContact;
    for (var contact in contacts) {
      if (contact.displayName.toLowerCase().contains(name)) {
        matchedContact = contact;
        break;
      }
    }

    // ❌ CONTACT NOT FOUND
    if (matchedContact == null) {
      await _speakRetry("notFound", name);
      await _restartMic(); // ✅ MIC RESTART
      return;
    }

    // ❌ NO PHONE NUMBER
    if (matchedContact.phones.isEmpty) {
      await _speakRetry("noNumber", matchedContact.displayName);
      await _restartMic(); // ✅ MIC RESTART
      return;
    }

    // ✅ CALL CONTACT
    String phoneNumber = matchedContact.phones.first.number;
    String msg;
    switch (widget.languageCode) {
      case 'hi-IN':
        msg = "${matchedContact.displayName} को कॉल किया जा रहा है।";
        break;
      case 'kn-IN':
        msg = "${matchedContact.displayName} ಗೆ ಕರೆ ಮಾಡಲಾಗುತ್ತಿದೆ.";
        break;
      default:
        msg = "Calling ${matchedContact.displayName}";
    }

    await voice.speak(msg, language: widget.languageCode);
    await FlutterPhoneDirectCaller.callNumber(phoneNumber);

    widget.onComplete();
    Navigator.pop(context);
  }

  Future<void> _speakRetry(String type, String name) async {
    String msg;
    switch (widget.languageCode) {
      case 'hi-IN':
        msg = type == "notFound"
            ? "$name मेरे संपर्कों में नहीं मिला। कृपया पुनः प्रयास करें।"
            : "$name का फ़ोन नंबर नहीं है।";
        break;
      case 'kn-IN':
        msg = type == "notFound"
            ? "$name ಸಂಪರ್ಕಗಳಲ್ಲಿ ಕಂಡುಬಂದಿಲ್ಲ. ದಯವಿಟ್ಟು ಮರುಪ್ರಯತ್ನಿಸಿ."
            : "$name ಗೆ ಫೋನ್ ಸಂಖ್ಯೆ ಇಲ್ಲ.";
        break;
      default:
        msg = type == "notFound"
            ? "$name not found in contacts. Please try again."
            : "$name does not have a phone number.";
    }
    await voice.speak(msg, language: widget.languageCode);
  }

  // ✅ ONLY NEW METHOD (MIC RESET)
  Future<void> _restartMic() async {
    voice.stopListening();
    _listening = false;
    await Future.delayed(const Duration(milliseconds: 600));
    await _askContactName();
  }

  @override
  void dispose() {
    voice.stopListening();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String title;
    switch (widget.languageCode) {
      case 'hi-IN':
        title = "आपातकालीन मदद";
        break;
      case 'kn-IN':
        title = "ತುರ್ತು ಸಹಾಯ";
        break;
      default:
        title = "Emergency Help";
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        backgroundColor: const Color(0xFF81D4FA),
        foregroundColor: Colors.black,
      ),
      body: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.help, size: 80, color: Colors.redAccent),
            SizedBox(height: 20),
            Text(
              "Listening for contact name...",
              style: TextStyle(fontSize: 18),
            ),
          ],
        ),
      ),
    );
  }
}
