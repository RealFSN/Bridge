import 'package:flutter/material.dart';
import 'package:introduction_screen/introduction_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'home.dart';

class AppIntroScreen extends StatelessWidget {
  const AppIntroScreen({super.key});

  void _onIntroEnd(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool("hasSeenIntro", true);
    
    if (context.mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeScreen())
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    const pageDecoration = PageDecoration(
      titleTextStyle: TextStyle(fontSize: 28.0, fontWeight: FontWeight.w700, color: Color(0xFF00A896)),
      bodyTextStyle: TextStyle(fontSize: 19.0, color: Colors.black87),
      bodyPadding: EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 16.0),
      pageColor: Colors.white,
      imagePadding: EdgeInsets.zero
    );
    
    return SafeArea(
      child: IntroductionScreen(
        globalBackgroundColor: Colors.white,
        pages: [
          PageViewModel(
            title: "Welcome to Bridge",
            body: "Your bidirectional sign language interpreter. Seamlessly bridge the gap between sign language and spoken words.",
            image: const Center(child: Icon(Icons.camera_alt, size: 100, color: Color(0xFF00A896))),
            decoration: pageDecoration,
          ),
          PageViewModel(
            title: "Welcome to Bridge",
            body:
                "Your bidirectional sign language interpreter. Seamlessly bridge the gap between sign language and spoken words.",
            image: const Center(
                child:
                    Icon(Icons.camera_alt, size: 100, color: Color(0xFF00A896))),
            decoration: pageDecoration,
          ),
          PageViewModel(
            title: "Welcome to Bridge",
            body: "Your bidirectional sign language interpreter. Seamlessly bridge the gap between sign language and spoken words.",
            image: const Center(child:Icon(Icons.camera_alt, size: 100, color: Color(0xFF00A896))),
            decoration: pageDecoration,
          ),
        ],
        onDone: () => _onIntroEnd(context),
        onSkip: () => _onIntroEnd(context),
        showBackButton: false,
        skipOrBackFlex: 0,
        nextFlex: 0,
        skip: const Text("Skip", style: TextStyle(fontWeight: FontWeight.w600, color: Colors.grey)),
        next: const Icon(Icons.arrow_forward, color: Color(0xFF00A896)),
        done: const Text('Done',style:TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF00A896))),
        dotsDecorator: const DotsDecorator(
          size: Size(10.0, 10.0),
          color: Color(0xFFBDBDBD),
          activeSize: Size(22.0, 10.0),
          activeColor: Color(0xFF00A896),
          activeShape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(25.0)),
          ),
        ),
      )
    );
  }
}