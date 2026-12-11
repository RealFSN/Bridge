// ------------------------------------------------
// EXPERIMENTAL FEATURE: External Device Connection
// ------------------------------------------------

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:network_info_plus/network_info_plus.dart';

enum ExternalDeviceConnectionStatus {
  idle,
  initializationError,
  listening,
  connected,
  standby
}

class ExternalDeviceConnectionManager {
  // Singleton Pattern Instance
  static final ExternalDeviceConnectionManager _instance =
      ExternalDeviceConnectionManager._internal();
  factory ExternalDeviceConnectionManager() => _instance;
  ExternalDeviceConnectionManager._internal();

  final NetworkInfo _networkInfo = NetworkInfo();
  static const int port = 8080;

  // Observable states for the UI Layer
  final ValueNotifier<ExternalDeviceConnectionStatus> status =
      ValueNotifier(ExternalDeviceConnectionStatus.idle);
  final ValueNotifier<String?> ipAddress = ValueNotifier(null);
  final ValueNotifier<String?> errorMessage = ValueNotifier(null);

  // Data pipelines for the Active Session Page
  final StreamController<Uint8List> _frameStreamController =
      StreamController<Uint8List>.broadcast();
  final StreamController<String> _logStreamController =
      StreamController<String>.broadcast();

  Stream<Uint8List> get frameStream => _frameStreamController.stream;
  Stream<String> get logStream => _logStreamController.stream;

  HttpServer? _httpServer;
  WebSocket? _currentWebSocket;
  StreamSubscription? _socketSubscription;

  /// Starts the background HTTP/WebSocket server engine
  Future<void> initializeServer() async {
    if (status.value != ExternalDeviceConnectionStatus.idle) return;

    try {
      String? ip = await _networkInfo.getWifiIP();
      if (ip == null || ip == '127.0.0.1') {
        _fail("Wi-Fi interface down. Verify local network connection status.");
        return;
      }

      ipAddress.value = ip;
      _httpServer = await HttpServer.bind(InternetAddress.anyIPv4, port);
      status.value = ExternalDeviceConnectionStatus.listening;
      debugPrint("✅ Server initialized on $ip:$port");

      _httpServer!.listen(_handleIncomingRequests, onError: (err) {
        debugPrint("❌ Core HttpServer Failure: $err");
      });
    } catch (e) {
      _fail("Initialization fault: $e");
    }
  }

  void _handleIncomingRequests(HttpRequest request) async {
    if (!WebSocketTransformer.isUpgradeRequest(request)) {
      request.response.statusCode = HttpStatus.forbidden;
      request.response.close();
      return;
    }

    debugPrint("🔄 Handshaking incoming peripheral socket upgrade...");
    WebSocket socket = await WebSocketTransformer.upgrade(
      request,
      compression: CompressionOptions.compressionOff,
    );

    _bindSocketToPipeline(socket);
  }

void _bindSocketToPipeline(WebSocket socket) {
    _socketSubscription?.cancel();
    _currentWebSocket?.close();

    _currentWebSocket = socket;
    debugPrint(
        "📡 PIPELINE: Attaching stream listener hooks to the fresh socket.");

    _socketSubscription = socket.listen((dynamic message) {
      if (message is String) {
        final text = message.trim();
        _logStreamController.add("Text Packet: $text");

        if (text.contains("External Device Connected:")) {
          // 🔥 FIX 1: Unconditionally enforce connected state upon handshake
          status.value = ExternalDeviceConnectionStatus.connected;
          debugPrint(
              "🚀 STATUS MUTATION: Connected handshake verified successfully.");
        }
      } else if (message is List<int>) {
        _frameStreamController.add(Uint8List.fromList(message));
      }

      _currentWebSocket?.add("ACK: Frame Render Complete.");
    }, onDone: () {
      // 🔥 FIX 2: Identity Guarding! Only the CURRENT active socket is allowed to trigger a standby state.
      if (_currentWebSocket == socket) {
        debugPrint(
            "ℹ️ PIPELINE NOTICE: Active connection terminated cleanly (onDone).");
        status.value = ExternalDeviceConnectionStatus.standby;
      } else {
        debugPrint(
            "👻 PIPELINE GHOST: Ignored late onDone from a stale socket connection.");
      }
    }, onError: (err) {
      // 🔥 FIX 3: Guard against old sockets throwing late exception errors
      if (_currentWebSocket == socket) {
        debugPrint(
            "❌ PIPELINE ERROR: Stream encountered exception error (onError): $err");
        status.value = ExternalDeviceConnectionStatus.standby;
      }
    });
  }

  /// Called when the user manually hits the 'X' button to exit the session
  void resetSession() {
    _socketSubscription?.cancel();
    _socketSubscription = null;
    _currentWebSocket?.close();
    _currentWebSocket = null;
    status.value = ExternalDeviceConnectionStatus.listening;
    debugPrint("🧹 Session reset. Port listening for fresh pairing sequences.");
  }

  /// Shuts down everything (called only when exiting the entire application layer)
  void shutdownAll() {
    resetSession();
    _httpServer?.close(force: true);
    _httpServer = null;
    status.value = ExternalDeviceConnectionStatus.idle;
    ipAddress.value = null;
    debugPrint("🛑 Infrastructure destroyed.");
  }

  void _fail(String message) {
    errorMessage.value = message;
    status.value = ExternalDeviceConnectionStatus.initializationError;
  }
}
