import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:image/image.dart' as img;

Uint8List convertCameraFrame(CameraImage cameraImage) {
  final width = cameraImage.width;
  final height = cameraImage.height;

  final converted = img.Image(width: width, height: height);

  if (cameraImage.format.group == ImageFormatGroup.yuv420) {
    if (cameraImage.planes.length < 3) {
      throw Exception('Invalid YUV camera frame.');
    }

    final yPlane = cameraImage.planes[0];
    final uPlane = cameraImage.planes[1];
    final vPlane = cameraImage.planes[2];

    for (int y = 0; y < height; y++) {
      for (int x = 0; x < width; x++) {
        final yIndex = y * yPlane.bytesPerRow + x;
        final uvIndex = (y ~/ 2) * uPlane.bytesPerRow +
            (x ~/ 2) * uPlane.bytesPerPixel!;

        final yy = yPlane.bytes[yIndex].toDouble();
        final u = uPlane.bytes[uvIndex].toDouble() - 128;
        final v = vPlane.bytes[uvIndex].toDouble() - 128;

        final r = (yy + 1.402 * v).round().clamp(0, 255);
        final g = (yy - 0.344136 * u - 0.714136 * v)
            .round().clamp(0, 255);
        final b = (yy + 1.772 * u).round().clamp(0, 255);

        converted.setPixelRgb(x, y, r, g, b);
      }
    }
  } else if (cameraImage.format.group == ImageFormatGroup.bgra8888) {
    final plane = cameraImage.planes.first;

    for (int y = 0; y < height; y++) {
      for (int x = 0; x < width; x++) {
        final index = y * plane.bytesPerRow + x * 4;
        final b = plane.bytes[index];
        final g = plane.bytes[index + 1];
        final r = plane.bytes[index + 2];

        converted.setPixelRgb(x, y, r, g, b);
      }
    }
  } else {
    throw Exception('Unsupported camera format: ${cameraImage.format.group}');
  }

  return Uint8List.fromList(img.encodeJpg(converted, quality: 75));
}
