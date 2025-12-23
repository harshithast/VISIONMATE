import 'dart:io';
import 'package:http/http.dart' as http;
import 'dart:convert';

class CurrencyService {
  final String apiUrl = "http://10.0.2.2:8000/predict_currency";

  Future<String> predictCurrency(File imageFile) async {
    final request = http.MultipartRequest("POST", Uri.parse(apiUrl));

    request.files.add(
      await http.MultipartFile.fromPath("file", imageFile.path),
    );

    final response = await request.send();
    final responseData = await response.stream.bytesToString();

    final decoded = json.decode(responseData);

    return decoded["prediction"] ?? "Unknown";
  }
}
