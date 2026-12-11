import 'dart:async'; // ضروري للمؤقت (Timer)
import 'package:bridge1/home.dart';
import 'package:bridge1/text_to.dart';
import 'package:flutter/material.dart';

class SignLanguageVideoPage extends StatefulWidget {
  // التعديل الأول: نغير النوع ليكون قائمة روابط صور
  final Map<String, String> imageSequence;
  final String translatedSentence;

  const SignLanguageVideoPage({super.key, required this.imageSequence, required this.translatedSentence});

  @override
  State<SignLanguageVideoPage> createState() => _SignLanguageVideoPageState();
}

class _SignLanguageVideoPageState extends State<SignLanguageVideoPage> {
  static const Color primaryColor = Color(0xFF00A896);
  
  int _currentIndex = 0; // مؤشر الصورة الحالية
  Timer? _timer; // مؤقت لتبديل الصور
  bool _isPlaying = true;
  
  List<String> unacceptedLetters = [" ", ".", ",", "?", "!", "-", "(", ")", "[", "]", ":", ";", "'", "`", "~"];
  
  @override
  void initState() {
    super.initState();
    _startAnimation(); // نبدأ عرض الصور فور دخول الصفحة
  }

  void _startAnimation() {
    _timer = Timer.periodic(const Duration(milliseconds: 600), (timer) {
      if (mounted) {
        setState(() {
          if (_currentIndex < widget.translatedSentence.length - 1) {
            _currentIndex++;
          } else {
            _timer?.cancel(); // التوقف عند آخر حرف/صورة
            _isPlaying = false;
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel(); // إيقاف المؤقت عند الخروج من الصفحة
    super.dispose();
  }

  void _repeatSequence() {
    _timer?.cancel();
    setState(() {
      _currentIndex = 0;
      _isPlaying = true;
    });
    _startAnimation();
  }

  Widget textSection(BuildContext context) {
    final String text = widget.translatedSentence;
    
    const TextStyle normalStyle = TextStyle(
      fontSize: 24,
      fontWeight: FontWeight.w500,
      color: Colors.black87
    );
    
    const TextStyle highlightStyle = TextStyle(
      fontSize: 32,
      fontWeight: FontWeight.bold,
      color: primaryColor,
      backgroundColor: Color(0x2200A896)
    );
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      alignment: Alignment.center,
      child: RichText(
        textAlign: TextAlign.center,
        text: TextSpan(
          style: normalStyle,
          children: List.generate(text.length, (index) {
            return TextSpan(
              text: text[index],
              style: index == _currentIndex ? highlightStyle : normalStyle,
            );
          })
        )
      )
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: primaryColor,
        elevation: 0,
        centerTitle: true,
        toolbarHeight: 80,
        title: const Text(
          "Sign Language Translation",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.home, color: Colors.white, size: 28),
            onPressed: () => Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const HomeScreen()),
              (route) => false,
            ),
          ),
          const SizedBox(width: 8),
        ],
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 20),
            textSection(context),
            const SizedBox(height: 20),
            // منطقة عرض الصور (بدل الفيديو)
            Expanded(
              flex: 5,
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.grey.shade100, // خلفية فاتحة للصور
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: primaryColor.withOpacity(0.2)),
                ),
                clipBehavior: Clip.hardEdge,
                child: widget.imageSequence.isEmpty
                    ? const Center(child: Text("No images found"))
                    : Center(
                        child: !unacceptedLetters.contains(widget.translatedSentence[_currentIndex]) ? 
                          Image.network(
                            widget.imageSequence[widget.translatedSentence[_currentIndex].toLowerCase()]!,
                            fit: BoxFit.contain,                     
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return const Center(child: CircularProgressIndicator(color: primaryColor));
                            },
                            errorBuilder: (context, error, stackTrace) {
                              debugPrint("Image Load Error: $error");
                              return const Icon(Icons.broken_image, size: 50, color: Colors.red);
                            },
                          )
                          : null,
                      ),
              ),
            ),

            const SizedBox(height: 30),

            // زر الإعادة
            SizedBox(
              width: double.infinity,
              height: 60,
              child: ElevatedButton.icon(
                onPressed: _repeatSequence,
                icon: const Icon(Icons.refresh, size: 28),
                label: const Text("Repeat Signs", 
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ),
              ),
            ),
            
            const SizedBox(height: 20),
            const Text(
              "The signs are shown sequentially to represent your message.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 13),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}