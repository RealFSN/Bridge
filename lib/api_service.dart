import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class ApiService {
  // --- Configuration ---
  final String _host = "reforest-fervor-fresh.ngrok-free.dev";

  String get _httpsBaseUrl => "http://$_host";
  String get _wsBaseUrl => "ws://$_host";

  WebSocketChannel? _wsChannel;

  // ---------------------------------------------------------
  // FUNCTION 1: Fetch Sign Languages
  // ---------------------------------------------------------
  Future<Map<String, String>?> fetchSignLanguages() async {
    final Uri url = Uri.parse('$_httpsBaseUrl/get-sl-lang-names');

    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        if (data['status'] == 'success') {
          final Map<String, dynamic> rawLanguages = data['languages'];
          return rawLanguages
              .map((key, value) => MapEntry(key.toString(), value.toString()));
        }
      }
      return null;
    } catch (e) {
      debugPrint("Network Error fetching sign languages: $e");
      return null;
    }
  }

  // ---------------------------------------------------------
  // FUNCTION 2: Sign Language Translation Stream (WebSocket)
  // ---------------------------------------------------------
  void startTranslationStream({
    required String languageId,
    required Function(Map<String, dynamic>) onResult,
    required VoidCallback onDone,
    required Function(dynamic) onError,
  }) {
    try {
      // تأكد أنك تستخدم ws:// وليس wss:// لأنك طلبت بدون s
      final String wsUrl = '$_wsBaseUrl/ws/sl/$languageId';

      _wsChannel = WebSocketChannel.connect(Uri.parse(wsUrl));

      _wsChannel!.stream.listen(
        (message) {
          // تحويل الرسالة لنص سواء كانت String أو Bytes
          final String stringMessage = message.toString();
          try {
            final Map<String, dynamic> data = jsonDecode(stringMessage);
            onResult(data);
          } catch (e) {
            debugPrint("Failed to parse WebSocket JSON: $e");
          }
        },
        onDone: () {
          _wsChannel = null;
          onDone();
        },
        onError: (error) {
          debugPrint("WebSocket Error: $error");
          _wsChannel = null;
          onError(error);
        },
      );
    } catch (e) {
      debugPrint("Failed to open WebSocket: $e");
      onError(e);
    }
  }

 // ---------------------------------------------------------
  // FUNCTION: رفع الفيديو (Upload Video)
  // ---------------------------------------------------------
  Future<String?> uploadVideo(String videoPath, String lang) async {
    // ⚠️ التعديل هنا: استخدمنا _httpBaseUrl (بدون s) ليتوافق مع اختيارك
    final String endpoint = "$_httpBaseUrl/upload-video/$lang";
    try {
      final File videoFile = File(videoPath);
      if (!await videoFile.exists()) {
        debugPrint("Error: Video file not found at $videoPath");
        return null;
      }
      var request = http.MultipartRequest("POST", Uri.parse(endpoint));
      var multipartFile = await http.MultipartFile.fromPath("file", videoFile.path);
      request.files.add(multipartFile);
      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);
      if (response.statusCode == 200) {
        var jsonResponse = jsonDecode(response.body);
        if (jsonResponse.containsKey("data")) {
          return jsonResponse['data'].toString();
        } else {
          return response.body;
        }
      } else {
        debugPrint("API Error: ${response.statusCode} - ${response.body}");
        return null;
      }
    } catch (e) {
      debugPrint("Exception during video translation request: $e");
      return null;
    }
  }
  
  Future<List<String>> fetchSignSequence(String language, String text) async {
    // Construct the URL matching your FastAPI route
    final Uri url = Uri.parse('$_httpsBaseUrl/get-sign-sequence/$language/$text');

    try {
      final response = await http.get(url);

      if (response.statusCode == 200) {
        // Decode the JSON response
        final Map<String, dynamic> data = jsonDecode(response.body);

        // Extract the 'sequence' list and cast it to a List<String>
        final List<dynamic> sequenceList = data['sequence'];
        return sequenceList.map((url) => url.toString()).toList();
      } else if (response.statusCode == 404) {
        print('No images found for this text.');
        return [];
      } else {
        throw Exception('Failed to load images. Status code: ${response.statusCode}');
      }
    } catch (e) {
      // Catch network errors (e.g., server down, no internet)
      throw Exception('Error fetching sign sequence: $e');
    }
  }

  // ---------------------------------------------------------
  // NEW FUNCTION 3: تحويل الصوت إلى نص (OpenAI Whisper)
  // ---------------------------------------------------------
  Future<String> speechToText(String audioPath) async {
    final url = Uri.parse("https://api.openai.com/v1/audio/transcriptions");
    
    var request = http.MultipartRequest("POST", url)
      ..headers["Authorization"] = "Bearer $_openAiKey"
      ..fields["model"] = "whisper-1"
      ..files.add(await http.MultipartFile.fromPath('file', audioPath));

    try {
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        return jsonDecode(response.body)['text'];
      } else {
        throw "فشل تحويل الصوت: ${response.statusCode}";
      }
    } catch (e) {
      throw "خطأ في اتصال Whisper: $e";
    }
  }

  // ---------------------------------------------------------
  // NEW FUNCTION 4: الترجمة إلى لغة الإشارة (Google Gemini)
  // ---------------------------------------------------------
  Future<String> translateText(String text, String targetLang) async {
    final url = Uri.parse("https://generativelanguage.googleapis.com/v1beta/models/gemini-3.1-Flash Lite:generateContent?key=$_geminiKey");

    final prompt = "Translate this text to $targetLang"
                   "Provide ONLY the translation NOTHING ELSE: $text";

    final body = {
      "contents": [{
        "parts": [{"text": prompt}]
      }]
    };

    try {
      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(body),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['candidates'][0]['content']['parts'][0]['text'].toString().trim();
      } else {
        throw "Gemini Error: ${response.statusCode}";
      }
    } catch (e) {
      throw "Error connecting to Gemini: $e";
    }
  }
}
