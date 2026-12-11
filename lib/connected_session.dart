// ------------------------------------------------
// EXPERIMENTAL FEATURE: External Device Connection
// ------------------------------------------------

import 'dart:async';
import 'dart:typed_data';
import 'package:bridge1/prediction_stream_smoother.dart';
import 'package:flutter/material.dart';
import 'connection_manager.dart';
import 'api_service.dart';

class ConnectedSessionPage extends StatefulWidget {
  const ConnectedSessionPage({super.key});
  
  @override
  State<ConnectedSessionPage> createState() => _ConnectedSessionPageState();
}

class _ConnectedSessionPageState extends State<ConnectedSessionPage> {
  final ExternalDeviceConnectionManager _manager =
      ExternalDeviceConnectionManager();
  final List<String> _sessionLogs = [];

  Uint8List? _latestFrameBytes;
  StreamSubscription? _frameSubscription;
  StreamSubscription? _logSubscription;
  
  ApiService _apiService = ApiService();
  
  String _liveTranslationText = "";
  
  final Color secondaryBg = Colors.grey.shade50;
  final Color primaryColor = const Color(0xFF00A99D);
  
  PredictionStreamSmoother _predictionSmoother = PredictionStreamSmoother();
  
  bool _isBackendBusy = false;

  @override
  void initState() {
    super.initState();
    
    _apiService.startTranslationStream(
      languageId: "1", 
      onResult: (Map<String, dynamic> data) {
        if (!mounted) return;
        final letter = data["label"];
        _isBackendBusy = false;
        
        debugPrint("Backend done with frame: $letter");
        
        setState(() {
          _liveTranslationText = _predictionSmoother.addLetterForSmoothing(letter);
        });
      },
      onDone: () {
        debugPrint("Translation stream closed by server.");
        _isBackendBusy = false;
      },
      onError: (error) {
        debugPrint("AI Server Error: $error");
        _isBackendBusy = false;
      }
    );

    _frameSubscription = _manager.frameStream.listen((bytes) {
      if (mounted) setState(() => _latestFrameBytes = bytes);
      
      if (!_isBackendBusy) {
        _isBackendBusy = true;
        _apiService.sendFrame(bytes);
        debugPrint("Backend is free. Frame accepted!");
      } else {
        debugPrint("Backend is busy. Frame Dropped!");
      }
    });

    _logSubscription = _manager.logStream.listen((logLine) {
      debugPrint("System Log: $logLine");
    });
  }
  
  void clearTranslation() {
    setState(() {
      _liveTranslationText = "";
      _predictionSmoother.resetPredictionSmoother();
    });
  }

  @override
  void dispose() {
    _frameSubscription?.cancel();
    _logSubscription?.cancel();
    _apiService.stopTranslationStream();
    super.dispose();
  }

@override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ExternalDeviceConnectionStatus>(
      valueListenable: _manager.status,
      builder: (context, status, _) {
        final bool isDeviceActive =
            (status == ExternalDeviceConnectionStatus.connected);
        // Tie the listening animation to the actual headset connection status
        final bool isRecording = isDeviceActive;

        return Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            title: const Text("Active Device Session",
                style: TextStyle(color: Colors.black87, fontSize: 18)),
            backgroundColor: Colors.white,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.close_rounded,
                  color: Colors.black87, size: 24),
              onPressed: () {
                _manager.resetSession();
                Navigator.pop(context);
              },
            ),
            actions: [
              // Clear text button for the user
              if (_liveTranslationText.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.delete_sweep_rounded,
                      color: Colors.black54),
                  onPressed: () {
                   clearTranslation();
                  },
                  tooltip: "Clear Translation",
                )
            ],
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Status Banner
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isDeviceActive
                          ? const Color(0xFFE6F7F4)
                          : Colors.amber[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: isDeviceActive
                              ? primaryColor.withOpacity(0.3)
                              : Colors.amber.withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        Icon(
                            isDeviceActive
                                ? Icons.link_rounded
                                : Icons.snooze_rounded,
                            color: isDeviceActive
                                ? primaryColor
                                : Colors.amber[800]),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            isDeviceActive
                                ? "Data Pipeline Operational"
                                : "Headset Suspended — Awaiting Wakeup Reconnect...",
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isDeviceActive
                                    ? primaryColor
                                    : Colors.amber[800]),
                          ),
                        )
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text("Incoming Video Feed",
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.black54)),
                  const SizedBox(height: 10),

                  // Camera Viewport
                  Container(
                    width: double.infinity,
                    height: 260,
                    decoration: BoxDecoration(
                        color: Colors.black,
                        borderRadius: BorderRadius.circular(16)),
                    clipBehavior: Clip.antiAlias,
                    child: _latestFrameBytes != null
                        ? Image.memory(_latestFrameBytes!,
                            fit: BoxFit.contain, gaplessPlayback: true)
                        : const Center(
                            child: Text("Awaiting camera frame bytes...",
                                style: TextStyle(color: Colors.white38))),
                  ),
                  const SizedBox(height: 24),

                  const Text("Live Translation",
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.black54)),
                  const SizedBox(height: 10),

                  // 🔥 NEW: Your customized translation text box
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(25),
                      decoration: BoxDecoration(
                        color: secondaryBg,
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: _liveTranslationText.isEmpty
                          ? Center(
                              child: Text(
                                isRecording
                                    ? "🎙️ Listening..."
                                    : "Translation will appear here",
                                style: TextStyle(
                                    color: isRecording
                                        ? primaryColor
                                        : Colors.grey,
                                    fontSize: 16),
                              ),
                            )
                          : SingleChildScrollView(
                              reverse:
                                  true, // Auto-scrolls to the newest text at the bottom
                              child: Text(
                                _liveTranslationText,
                                style: const TextStyle(
                                    color: Colors.black87,
                                    fontSize: 18,
                                    height: 1.6),
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
