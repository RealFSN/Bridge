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

      // 1. إذا كان المدخل صوتياً (ملف .aac من المسجل)
      if (audioPath != null && audioPath.isNotEmpty) {
        // نرسل ملف الصوت لخدمة Whisper لتحويله إلى نص
        textToProcess = await _apiService.speechToText(audioPath);
      } 
      // 2. إذا كان المدخل نصاً كتبه المستخدم في الـ TextField
      else if (text != null && text.isNotEmpty) {
        textToProcess = text;
      }

      // التحقق من أننا حصلنا على محتوى قبل المتابعة
      if (textToProcess.isEmpty) {
        throw "لم نتمكن من الحصول على نص للمعالجة، تأكد من التسجيل أو الكتابة.";
      }

      // 3. إرسال النص النهائي لـ Gemini لتحويله لأسلوب لغة الإشارة (Gloss)
      // طلبنا منه في الـ ApiService أن يعيد كلمات مفتاحية (مثلاً: أنا - مدرسة - ذهاب)
      String signGloss = await _apiService.translateToSignGloss(
        textToProcess, 
        targetLang
      );

      // نرجع النتيجة النهائية بعد تنظيفها
      return signGloss.trim();
      
    } catch (e) {
      // إرسال الخطأ لواجهة المستخدم لعرضه في صفحة المعالجة
      throw "خطأ في محرك الترجمة: $e";
    }
  }

  /// هذه الدالة تربط النتيجة النصية (Gloss) بملف الفيديو
  /// حالياً تعيد فيديو تجريبي، ويمكنك تطويرها لاحقاً لتبحث في مجلد الفيديوهات الخاص بك
  String getVideoUrlForGloss(String gloss) {
    // مستقبلاً يمكنك جعلها هكذا:
    // return "assets/videos/${gloss.replaceAll(' - ', '_').toLowerCase()}.mp4";
    
    return "https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4";
  }
}