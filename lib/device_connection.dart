// ------------------------------------------------
// EXPERIMENTAL FEATURE: External Device Connection
// ------------------------------------------------
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'connection_manager.dart'; // Import updated name
import 'connected_session.dart';

class DeviceConnectionPage extends StatefulWidget {
  const DeviceConnectionPage({super.key});

  @override
  State<DeviceConnectionPage> createState() => _DeviceConnectionPageState();
}

class _DeviceConnectionPageState extends State<DeviceConnectionPage> {
  final ExternalDeviceConnectionManager _manager = ExternalDeviceConnectionManager();

  final Color primaryColor = const Color(0xFF00A99D);
  final Color secondaryBg = Colors.grey.shade50;

  @override
  void initState() {
    super.initState();
    _manager.initializeServer();
    _manager.status.addListener(_onStatusChanged);
  }

void _onStatusChanged() {
    if (_manager.status.value == ExternalDeviceConnectionStatus.connected &&
        mounted) {
      // 🔥 THE FIX: ModalRoute Guard
      // Only push the session screen if we are actively viewing the setup guide.
      // If we are already on the active session screen, ignore the status update and let the stream run!
      if (ModalRoute.of(context)?.isCurrent == true) {
        Future.microtask(() {
          if (!mounted) return;

          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ConnectedSessionPage()),
          );
        });
      }
    }
  }

  @override
  void dispose() {
    _manager.status.removeListener(_onStatusChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("External Device Setup",
            style: TextStyle(
                color: Colors.black87,
                fontSize: 18,
                fontWeight: FontWeight.w600)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: SafeArea(
        child: ValueListenableBuilder<ExternalDeviceConnectionStatus>(
          valueListenable: _manager.status,
          builder: (context, status, _) {
            // ERROR STATE
            if (status == ExternalDeviceConnectionStatus.initializationError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.wifi_off_rounded,
                          size: 64, color: Colors.red[300]),
                      const SizedBox(height: 16),
                      Text(
                        _manager.errorMessage.value ?? "Network Error",
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.redAccent, fontSize: 16),
                      ),
                    ],
                  ),
                ),
              );
            }

            // LOADING STATE
            if (status == ExternalDeviceConnectionStatus.idle) {
              return Center(
                  child: CircularProgressIndicator(color: primaryColor));
            }

            // READY STATE (The User Guide & QR Code)
            return SingleChildScrollView(
              padding:
                  const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Connect your External Device",
                    style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Follow these steps to securely link your external device's camera feed to this device.",
                    style: TextStyle(
                        fontSize: 14, color: Colors.grey[600], height: 1.5),
                  ),
                  const SizedBox(height: 32),

                  // STEP 1
                  _buildGuideStep(
                    stepNumber: "1",
                    icon: Icons.wifi_rounded,
                    title: "Check Wi-Fi Network",
                    description:
                        "Ensure your phone and your External Device are connected to the exact same Wi-Fi network.",
                  ),

                  // STEP 2
                  _buildGuideStep(
                    stepNumber: "2",
                    icon: Icons
                        .headset_mic_rounded, // Best approximate for VR headset
                    title: "Launch VR Application",
                    description:
                        "Open the app on your external device.",
                  ),

                  // STEP 3
                  _buildGuideStep(
                    stepNumber: "3",
                    icon: Icons.qr_code_scanner_rounded,
                    title: "Scan to Connect",
                    description:
                        "Scan the QR code below to connect your External Device to this device.",
                    isLast: true,
                  ),

                  const SizedBox(height: 40),

                  // QR CODE DISPLAY
                  Center(
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 20,
                                offset: const Offset(0, 10),
                              )
                            ],
                            border: Border.all(color: Colors.grey.shade100),
                          ),
                          child: QrImageView(
                            data:
                                "ws://${_manager.ipAddress.value}:${ExternalDeviceConnectionManager.port}",
                            version: QrVersions.auto,
                            size: 200.0,
                            eyeStyle: QrEyeStyle(
                                eyeShape: QrEyeShape.square,
                                color: primaryColor),
                            dataModuleStyle: const QrDataModuleStyle(
                                dataModuleShape: QrDataModuleShape.square,
                                color: Colors.black87),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: primaryColor)),
                            const SizedBox(width: 12),
                            Text(
                              "Awaiting external device connection...",
                              style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey[600],
                                  fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                        const SizedBox(height: 40), // Bottom padding
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
  
  Widget _buildGuideStep(
      {required String stepNumber,
      required IconData icon,
      required String title,
      required String description,
      bool isLast = false}) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left Column (Number & Line)
          Column(
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: secondaryBg,
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: primaryColor.withOpacity(0.5), width: 2),
                ),
                child: Text(
                  stepNumber,
                  style: TextStyle(
                      color: primaryColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 14),
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    color: Colors.grey.shade200,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 16),
          // Right Column (Text Content)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                  bottom: isLast ? 0 : 24.0), // Spacing between steps
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(icon, size: 20, color: Colors.black87),
                      const SizedBox(width: 8),
                      Text(title,
                          style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    description,
                    style: TextStyle(
                        fontSize: 14, color: Colors.grey[600], height: 1.4),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
