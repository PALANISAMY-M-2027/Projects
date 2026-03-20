import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/constants.dart';

class ApiService {
  Future<Map<String, dynamic>> post(Map<String, dynamic> data) async {
    try {
      var response = await http.post(
        Uri.parse(AppConstants.apiUrl),
        headers: {"Content-Type": "text/plain"},
        body: jsonEncode(data),
      );

      // Handle Google Apps Script redirects (302)
      if (response.statusCode == 302) {
        final location = response.headers['location'];
        if (location != null) {
          response = await http.get(Uri.parse(location));
        }
      }

      if (response.statusCode == 200) {
        // Log the response to help debug if it's returning HTML instead of JSON
        print("API Response Body: ${response.body}");
        try {
          return jsonDecode(response.body);
        } catch (e) {
          throw Exception(
            "Received invalid JSON. Response was: ${response.body.substring(0, response.body.length > 100 ? 100 : response.body.length)}...",
          );
        }
      } else {
        throw Exception("Server Error: ${response.statusCode}");
      }
    } catch (e) {
      throw Exception("Connection Error: $e");
    }
  }
}
