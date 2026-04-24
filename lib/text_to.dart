import 'package:bridge1/api_service.dart';
import 'package:bridge1/home.dart';
import 'package:bridge1/processing_screen.dart';
import 'package:bridge1/vedio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:language_picker/language_picker.dart';
import 'package:language_picker/languages.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'package:bridge1/translation_engine.dart';
class VoiceTextToSignPage extends StatefulWidget {
  const VoiceTextToSignPage({super.key});
  @override
  State<VoiceTextToSignPage> createState() => _VoiceTextToSignPageState();
}

class _VoiceTextToSignPageState extends State<VoiceTextToSignPage> {
  static const Color primaryColor = Color(0xFF00A896);
  static const Color secondaryBg = Color(0xFFF0FAFA);

  final TranslationEngine _engine = TranslationEngine();
  final ApiService _apiService = ApiService();

  Language _selectedLanguage = Languages.english;
  final TextEditingController _textController = TextEditingController();
  bool hasInput = false;

  final FlutterSoundRecorder _recorder = FlutterSoundRecorder();
  bool isRecording = false;
  String? _audioPath;

  Map<String, String> _signLanguages = {};
  String? _selectedSignLanguageId;
  bool _isLoadingSignLanguages = true;

  @override
  void initState() {
    super.initState();
    loadLanguages();
    _initRecorder();
  }

    Future<void> loadLanguages() async {
    final fetchedLanguages = await _apiService.fetchSignLanguages();

    if (fetchedLanguages == null) {
      debugPrint(
          "Error: Couldn't load sign languages. fetched langauges are null");
    }

    if (mounted) {
      setState(() {
        _signLanguages = fetchedLanguages ?? {};
        if (_signLanguages.isNotEmpty) {
          _selectedSignLanguageId = _signLanguages.keys.first;
        }
        _isLoadingSignLanguages = false;
      });
    }
  }

  Future<void> _initRecorder() async {
    try {
      if (!kIsWeb) {
        final status = await Permission.microphone.request();
        if (status != PermissionStatus.granted) {
          debugPrint("Microphone permission not granted");
        }
      }
      await _recorder.openRecorder();
      debugPrint("✅ Recorder initialized");
    } catch (e) {
      debugPrint("❌ Recorder initialization error: $e");
    }
  }

  void _navigateToProcessing(String title, String subtitle, String input, bool isFile) async {
    String textToProcess = isFile ? await _apiService.speechToText(input) : input;
    Future<List<String>> translationTask = _apiService.fetchSignSequence(_selectedSignLanguageId!, textToProcess);
    
    _apiService.speechToText(input);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProcessingPage(
          title: title,
          subtitle: subtitle,
          // سيتعرف الـ ProcessingPage تلقائياً على النوع الجديد
          requestFuture: translationTask, 
          onSuccess: (imagesList) { // هنا imagesList أصبحت قائمة روابط الصور
            if (!mounted) return;
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => SignLanguageVideoPage(
                  // نمرر القائمة كاملة لصفحة العرض
                  imageSequence: imagesList, 
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _pickAudioFile() async {
    try {
      const XTypeGroup typeGroup = XTypeGroup(
        label: 'audio',
        extensions: <String>['mp3', 'wav', 'aac', 'm4a'],
      );
      final XFile? file =
          await openFile(acceptedTypeGroups: <XTypeGroup>[typeGroup]);
      if (file != null) {
        _navigateToProcessing(
            "Processing Audio File", "Uploading to server...", file.path, true);
      }
    } catch (e) {
      debugPrint("❌ File Selection Error: $e");
    }
  }

  void _translateText() {
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    _navigateToProcessing("Processing Text", "Sending to AI Engine...", text, false);
  }

  Future<void> _toggleRecording() async {
    try {
      if (!isRecording) {
        final dir = await getTemporaryDirectory();
        final path = '${dir.path}/voice_record.aac';
        await _recorder.startRecorder(toFile: path, codec: Codec.aacADTS);
        setState(() => isRecording = true);
      } else {
        final path = await _recorder.stopRecorder();
        setState(() => isRecording = false);
        if (path != null) {
          _navigateToProcessing(
              "Processing Voice", "Analyzing audio...", path, true);
        }
      }
    } catch (e) {
      debugPrint("❌ Recording Error: $e");
      setState(() => isRecording = false);
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    _recorder.closeRecorder();
    super.dispose();
  }

  Widget _buildLanguageItem(Language language) => Row(
        children: [
          const Icon(Icons.language, size: 20, color: primaryColor),
          const SizedBox(width: 10),
          Text("${language.name} (${language.isoCode.toUpperCase()})"),
        ],
      );

  void _openLanguagePickerDialog() {
    showDialog(
      context: context,
      builder: (context) => Theme(
        data: Theme.of(context).copyWith(primaryColor: primaryColor),
        child: LanguagePickerDialog(
          titlePadding: const EdgeInsets.all(15),
          isSearchable: true,
          title: const Text('Select Input Language'),
          onValuePicked: (Language language) =>
              setState(() => _selectedLanguage = language),
          itemBuilder: _buildLanguageItem,
        ),
      ),
    );
  }

  Widget _buildSignLanguageDropdown() {
    if (_isLoadingSignLanguages) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 10),
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2, color: primaryColor),
        ),
      );
    }

    if (_signLanguages.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 10),
        child: Icon(Icons.error_outline, color: Colors.red),
      );
    }

    return SizedBox(
      height: 40,
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: primaryColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: _selectedSignLanguageId,
            focusColor: Colors.transparent,
            dropdownColor: Colors.white,
            style: const TextStyle(
                color: primaryColor, fontWeight: FontWeight.bold, fontSize: 14),
            icon: const Icon(Icons.arrow_drop_down, color: primaryColor),
            isDense: true,
            onChanged: (String? newValue) {
              setState(() {
                _selectedSignLanguageId = newValue;
              });
              FocusManager.instance.primaryFocus?.unfocus();
            },
            items:
                _signLanguages.entries.map<DropdownMenuItem<String>>((entry) {
              return DropdownMenuItem<String>(
                value: entry.key,
                child: Text(entry.value),
              );
            }).toList(),
          ),
        ),
      ),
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
        toolbarHeight: 70,
        title: const Text("Text / Voice to sign",
            style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 20)),
        leading: IconButton(
          icon: const Icon(Icons.home, color: Colors.white, size: 28),
          onPressed: () => Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const HomeScreen()),
              (route) => false),
        ),
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(20))),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Input Language",
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            _buildSignLanguageDropdown(),
            const SizedBox(height: 25),
            const Text("Type Your Message",
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                  color: secondaryBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.grey.shade200)),
              child: TextField(
                controller: _textController,
                maxLines: 12,
                decoration: const InputDecoration(
                    hintText: "Type your message here...",
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.all(20)),
                onChanged: (val) =>
                    setState(() => hasInput = val.trim().isNotEmpty),
              ),
            ),
            const SizedBox(height: 25),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                    backgroundColor:
                        hasInput ? primaryColor : Colors.grey.shade300,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15)),
                    elevation: 0),
                onPressed: hasInput ? _translateText : null,
                icon: const Icon(Icons.translate),
                label: const Text("Translate Text",
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 15),
            const Center(
                child: Text("OR", style: TextStyle(color: Colors.grey))),
            const SizedBox(height: 15),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                    backgroundColor: isRecording ? Colors.red : primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15)),
                    elevation: 0),
                onPressed: _toggleRecording,
                icon: Icon(isRecording ? Icons.stop : Icons.mic),
                label: Text(
                    isRecording ? "Stop Recording" : "Start Voice Recording",
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 15),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: primaryColor, width: 2),
                    foregroundColor: primaryColor,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15))),
                onPressed: _pickAudioFile,
                icon: const Icon(Icons.music_note),
                label: const Text("Upload Audio File",
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
