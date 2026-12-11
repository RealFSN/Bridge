import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:http_parser/http_parser.dart';
import 'package:file_selector/file_selector.dart';

class ApiService {
  final String _host = "6587645.xyz";

  String get _httpsBaseUrl => "https://$_host";
  String get _wsBaseUrl => "wss://$_host";

  WebSocketChannel? _wsChannel;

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

  void startTranslationStream({
    required String languageId,
    required Function(Map<String, dynamic>) onResult,
    required VoidCallback onDone,
    required Function(dynamic) onError,
  }) {
    try {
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

  void sendFrame(Uint8List frameData) {
    if (_wsChannel != null && _wsChannel!.sink != null) {
      _wsChannel!.sink.add(frameData);
    } else {
      debugPrint("Cannot send frame: WebSocket is not connected.");
    }
  }
  
  void stopTranslationStream() {
    if (_wsChannel != null) {
      _wsChannel!.sink.close();
      _wsChannel = null;
      debugPrint("WebSocket connection closed by user.");
    }
  }

  Future<String?> uploadVideo(String videoPath, String lang) async {
    final String endpoint = "$_httpsBaseUrl/upload-video/$lang";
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
  
  Future<Map<String, String>> fetchSignSequence(String language, String text) async {
    // Construct the URL matching your FastAPI route
    final Uri url = Uri.parse('$_httpsBaseUrl/get-sign-sequence/$language/$text');

    try {
      final response = await http.get(url);

      if (response.statusCode == 200) {
        // Decode the JSON response
        final Map<String, dynamic> data = jsonDecode(response.body);

        // Extract the 'sequence' list and cast it to a List<String>
        final Map<String, dynamic> imgMap = data['image_map'];
        return imgMap.map((key, val) => MapEntry(key, _httpsBaseUrl + val.toString()));
      } else if (response.statusCode == 404) {
        return {};
      } else {
        throw Exception('Failed to load images. Status code: ${response.statusCode}');
      }
    } catch (e) {
      // Catch network errors (e.g., server down, no internet)
      throw Exception('Error fetching sign sequence: $e');
    }
  }

  // Future<String> speechToText(String language, String audioPath) async {
  //   var resultMap = await processBridge(language: language, text: null, audioPath: audioPath);
  //   return resultMap["translated_text"].toString();
  // }

  // Future<String> translateText(String text, String targetLang) async {
  //   var resultMap = await processBridge(language: targetLang, text: text, audioPath: null);
  //   Map<String, String> results = {
  //     "translated_text": resultMap[""] 
  //   };
  //   return resultMap["translated_text"].toString();
  // }
  
  Future<Map<String, String>> processTextAndAudio({
    required String language,
    String? text,
    XFile? audioFile
  }) async {
    
    if (text != null && audioFile != null) {
      throw "Input Error";
    }
    
    var url = Uri.parse('$_httpsBaseUrl/process-bridge/');

    // 1. Create the Multipart Request
    var request = http.MultipartRequest('POST', url);

    // 2. Add text fields
    request.fields['language'] = language;
    if (text != null) {
      request.fields['text'] = text;
    }

    // 3. Add audio file if it exists
    if (audioFile != null) {
      request.files.add(
        await http.MultipartFile.fromPath(
          'audio', // This must match the parameter name in your FastAPI code
          audioFile.path,
          filename: audioFile.name,
          contentType: audioFile.mimeType == null ? null : MediaType.parse(audioFile.mimeType!),
        ),
      );
    }

    try {
      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        return data.map((key, value) => MapEntry(key, value.toString()));
      }
      else {
        throw "Invalid Response: ${response.body}";
      }
    } catch (e) {
      print("Connection Exception: $e");
      throw "Connection Error";
    }
  }
}
