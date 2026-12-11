import 'package:image/image.dart' as imglib;
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';

/// Converts a CameraImage to a JPEG byte array natively for network transmission
// Uint8List prepareFrameForNetwork(CameraImage image, int sensorOrientation) {
//   final int width = image.width;
//   final int height = image.height;

//   // 1. Allocate a single contiguous list for the NV21 format
//   final int ySize = width * height;
//   final int uvSize = (width * height) ~/ 2;
//   final Uint8List nv21Bytes = Uint8List(ySize + uvSize);

//   // Extract raw planes
//   final Uint8List yPlane = image.planes[0].bytes;
//   final Uint8List uPlane = image.planes[1].bytes;
//   final Uint8List vPlane = image.planes[2].bytes;
//   final int uvPixelStride = image.planes[1].bytesPerPixel ?? 1;

//   // Copy Y plane
//   nv21Bytes.setRange(0, ySize, yPlane);

//   // Interleave V and U planes for NV21
//   int uvIndex = 0;
//   for (int i = ySize; i < nv21Bytes.length; i += 2) {
//     nv21Bytes[i] = vPlane[uvIndex];
//     nv21Bytes[i + 1] = uPlane[uvIndex];
//     uvIndex += uvPixelStride;
//   }

//   // 2. Pass to OpenCV C++ layer
//   final cv.Mat yuvMat = cv.Mat.fromList(
//     height + (height ~/ 2),
//     width,
//     cv.MatType.CV_8UC1,
//     nv21Bytes,
//   );

//   // 3. Convert to RGB (Crucial for your backend)
//   cv.Mat rgbMat = cv.cvtColor(yuvMat, cv.COLOR_YUV2RGB_NV21);
//   yuvMat.dispose();

//   // 4. Handle Rotation
//   if (sensorOrientation == 90) {
//     final rotated = cv.rotate(rgbMat, cv.ROTATE_90_CLOCKWISE);
//     rgbMat.dispose();
//     rgbMat = rotated;
//   } else if (sensorOrientation == 270) {
//     final rotated = cv.rotate(rgbMat, cv.ROTATE_90_COUNTERCLOCKWISE);
//     rgbMat.dispose();
//     rgbMat = rotated;
//   } else if (sensorOrientation == 180) {
//     final rotated = cv.rotate(rgbMat, cv.ROTATE_180);
//     rgbMat.dispose();
//     rgbMat = rotated;
//   }

//   final params = cv.VecI32.fromList([cv.IMWRITE_JPEG_QUALITY, 70]);

//   // 5. Compress to JPEG natively
//   // Quality 70 keeps the file tiny (around 40-80 KB) while preserving details
//   final (success, jpegBytes) = cv.imencode(".jpg", rgbMat, params: params);
//   rgbMat.dispose();
//   params.dispose();

//   if (!success) {
//     throw Exception("OpenCV failed to encode JPEG");
//   }

//   // Return the compressed bytes ready for your HTTP POST / WebSocket stream
//   return jpegBytes;
// }

imglib.Image convertYUV420ToImage(CameraImage cameraImage) {
  final imageWidth = cameraImage.width;
  final imageHeight = cameraImage.height;

  final yBuffer = cameraImage.planes[0].bytes;
  final uBuffer = cameraImage.planes[1].bytes;
  final vBuffer = cameraImage.planes[2].bytes;

  final int yRowStride = cameraImage.planes[0].bytesPerRow;
  final int yPixelStride = cameraImage.planes[0].bytesPerPixel!;

  final int uvRowStride = cameraImage.planes[1].bytesPerRow;
  final int uvPixelStride = cameraImage.planes[1].bytesPerPixel!;

  final image = imglib.Image(width: imageWidth, height: imageHeight);

  for (int h = 0; h < imageHeight; h++) {
    int uvh = (h / 2).floor();

    for (int w = 0; w < imageWidth; w++) {
      int uvw = (w / 2).floor();

      final yIndex = (h * yRowStride) + (w * yPixelStride);

      // Y plane should have positive values belonging to [0...255]
      final int y = yBuffer[yIndex];

      // U/V Values are subsampled i.e. each pixel in U/V chanel in a
      // YUV_420 image act as chroma value for 4 neighbouring pixels
      final int uvIndex = (uvh * uvRowStride) + (uvw * uvPixelStride);

      // U/V values ideally fall under [-0.5, 0.5] range. To fit them into
      // [0, 255] range they are scaled up and centered to 128.
      // Operation below brings U/V values to [-128, 127].
      final int u = uBuffer[uvIndex];
      final int v = vBuffer[uvIndex];

      // Compute RGB values per formula above.
      int r = (y + v * 1436 / 1024 - 179).round();
      int g = (y - u * 46549 / 131072 + 44 - v * 93604 / 131072 + 91).round();
      int b = (y + u * 1814 / 1024 - 227).round();

      r = r.clamp(0, 255);
      g = g.clamp(0, 255);
      b = b.clamp(0, 255);

      image.setPixelRgb(w, h, r, g, b);
    }
  }

  return image;
}

Future<Uint8List> processCameraImageInIsolate(Map<String, dynamic> params) async {
  final CameraImage image = params["image"];
  final int sensorOrientation = params['sensorOrientation'];
  
  // 1. Do the heavy math to convert YUV to RGB
  imglib.Image img = convertYUV420ToImage(image);

  img = imglib.copyRotate(img, angle: sensorOrientation);

  // // 2. Encode it as a JPEG so OpenCV can read it!
  // // Quality 70 is a good balance of speed and YOLOv8 accuracy
  final List<int> jpegData = imglib.encodeJpg(img, quality: 70);

  return Uint8List.fromList(jpegData);
}