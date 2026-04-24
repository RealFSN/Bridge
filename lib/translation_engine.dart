import 'api_service.dart';

class TranslationEngine {
  // إنشاء نسخة من ApiService لاستخدامها في العمليات
  final ApiService _apiService = ApiService();

  /// هذه هي الدالة الأساسية التي تستدعيها من ملف text_to.dart
  /// تتعامل مع (نص يدويا) أو (مسار ملف صوتي مسجل)
  Future<String> translateInput({
    String? text,
    String? audioPath,
    required String targetLang,
  }) async {
    try {
      String textToProcess = "";

      if (audioPath != null && audioPath.isNotEmpty) {
        textToProcess = await _apiService.speechToText(audioPath);
      }
      else if (text != null && text.isNotEmpty) {
        textToProcess = text;
      }

      if (textToProcess.isEmpty) {
        throw "We don't have or couldn't get the text to translate";
      }
      
      String translatedText = await _apiService.translateText(
        textToProcess, 
        targetLang
      );

      // نرجع النتيجة النهائية بعد تنظيفها
      return translatedText.trim();
      
    } catch (e) {
      // إرسال الخطأ لواجهة المستخدم لعرضه في صفحة المعالجة
      throw "Error in the translation engine: $e";
    }
  }
}