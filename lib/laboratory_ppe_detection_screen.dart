
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;

import 'laboratory_ppe_detection_service.dart';

class LaboratoryPpeDetectionScreen extends StatefulWidget {
  const LaboratoryPpeDetectionScreen({super.key});

  @override
  State<LaboratoryPpeDetectionScreen> createState() =>
      _LaboratoryPpeDetectionScreenState();
}

class _LaboratoryPpeDetectionScreenState
    extends State<LaboratoryPpeDetectionScreen> {
  final LaboratoryPpeDetectionService _service =
  LaboratoryPpeDetectionService();

  CameraController? _cameraController;

  Uint8List? _selectedImage;
  Future<Size>? _imageSizeFuture;

  List<SkillPilotDetection> _detections = [];

  Size? _liveImageSize;

  bool _isCameraInitializing = false;
  bool _isDetecting = false;
  bool _isLoadingModel = false;
  bool _isLiveMode = false;
  bool _isProcessingFrame = false;
  bool _hasCompletedDetection = false;

  DateTime _lastFrameTime = DateTime.fromMillisecondsSinceEpoch(0);

  String? _errorMessage;

  static const Color primaryColor = Color(0xFF5147A8);
  static const Color darkColor = Color(0xFF25245A);

  static const Duration frameInterval =
  Duration(milliseconds: 700);

  Future<Size> _getImageSize(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    final image = frame.image;

    final size = Size(
      image.width.toDouble(),
      image.height.toDouble(),
    );

    image.dispose();
    codec.dispose();

    return size;
  }

  // ---------------------------------------------------------
  // GALLERY
  // ---------------------------------------------------------

  Future<void> _pickImage() async {
    await _stopCamera();

    try {
      final file = await FilePicker.pickFile(
        type: FileType.image,
      );

      if (file == null || !mounted) return;

      final bytes = await file.readAsBytes();

      if (bytes.isEmpty) {
        throw Exception('Image file empty hai.');
      }

      setState(() {
        _selectedImage = bytes;
        _imageSizeFuture = _getImageSize(bytes);
        _detections = [];
        _hasCompletedDetection = false;
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gallery error: $e';
      });
    }
  }

  // ---------------------------------------------------------
  // CAMERA INITIALIZATION
  // ---------------------------------------------------------

  Future<void> _openLiveCamera() async {
    if (_isCameraInitializing || _isLiveMode) return;

    setState(() {
      _isCameraInitializing = true;
      _errorMessage = null;
      _detections = [];
      _selectedImage = null;
      _hasCompletedDetection = false;
    });

    CameraController? controller;

    try {
      final cameras = await availableCameras();

      if (cameras.isEmpty) {
        throw Exception('Device camera available nahi hai.');
      }

      final camera = cameras.firstWhere(
            (item) =>
        item.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      controller = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );

      await controller.initialize();

      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _isLoadingModel = true;
      });

      await _service.loadModel();

      if (!mounted) {
        await controller.dispose();
        return;
      }

      _cameraController = controller;

      await controller.startImageStream(_processCameraFrame);

      if (!mounted) {
        await _stopCamera();
        return;
      }

      setState(() {
        _isLiveMode = true;
        _isLoadingModel = false;
        _isCameraInitializing = false;
      });
    } catch (e) {
      if (controller != null) {
        try {
          if (controller.value.isStreamingImages) {
            await controller.stopImageStream();
          }
          await controller.dispose();
        } catch (_) {}
      }

      _cameraController = null;

      if (!mounted) return;

      setState(() {
        _isLiveMode = false;
        _isLoadingModel = false;
        _isCameraInitializing = false;
        _errorMessage = 'Camera start error: $e';
      });
    }
  }

  // ---------------------------------------------------------
  // CAMERA FRAME TO RGB/JPEG
  // ---------------------------------------------------------

  Uint8List _convertCameraFrame(CameraImage cameraImage) {
    final width = cameraImage.width;
    final height = cameraImage.height;

    final converted = img.Image(
      width: width,
      height: height,
    );

    if (cameraImage.format.group == ImageFormatGroup.yuv420) {
      if (cameraImage.planes.length < 3) {
        throw Exception('Invalid YUV camera frame.');
      }

      final yPlane = cameraImage.planes[0];
      final uPlane = cameraImage.planes[1];
      final vPlane = cameraImage.planes[2];

      for (int y = 0; y < height; y++) {
        for (int x = 0; x < width; x++) {
          final yIndex =
              y * yPlane.bytesPerRow + x;

          final uvIndex =
              (y ~/ 2) * uPlane.bytesPerRow +
                  (x ~/ 2) * uPlane.bytesPerPixel!;

          final yy = yPlane.bytes[yIndex].toDouble();
          final u = uPlane.bytes[uvIndex].toDouble() - 128;
          final v = vPlane.bytes[uvIndex].toDouble() - 128;

          final r = (yy + 1.402 * v).round().clamp(0, 255);
          final g = (yy - 0.344136 * u - 0.714136 * v)
              .round()
              .clamp(0, 255);
          final b = (yy + 1.772 * u).round().clamp(0, 255);

          converted.setPixelRgb(x, y, r, g, b);
        }
      }
    } else if (cameraImage.format.group ==
        ImageFormatGroup.bgra8888) {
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
      throw Exception(
        'Unsupported camera format: ${cameraImage.format.group}',
      );
    }

    return Uint8List.fromList(
      img.encodeJpg(converted, quality: 75),
    );
  }

  // ---------------------------------------------------------
  // REAL-TIME DETECTION
  // ---------------------------------------------------------

  Future<void> _processCameraFrame(CameraImage frame) async {
    if (!_isLiveMode &&
        (_cameraController == null ||
            !_cameraController!.value.isStreamingImages)) {
      return;
    }

    if (_isProcessingFrame || !_service.isLoaded) return;

    final now = DateTime.now();

    if (now.difference(_lastFrameTime) < frameInterval) {
      return;
    }

    _lastFrameTime = now;
    _isProcessingFrame = true;

    try {
      final bytes = _convertCameraFrame(frame);

      final results = await _service.detectObjects(
        imageBytes: bytes,
      );

      if (!mounted || !_isLiveMode) return;

      setState(() {
        _liveImageSize = Size(
          frame.width.toDouble(),
          frame.height.toDouble(),
        );
        _detections = results;
        _hasCompletedDetection = true;
      });
    } catch (e) {
      debugPrint('LIVE PPE DETECTION ERROR: $e');
    } finally {
      _isProcessingFrame = false;
    }
  }

  // ---------------------------------------------------------
  // STOP CAMERA
  // ---------------------------------------------------------

  Future<void> _stopCamera() async {
    final controller = _cameraController;

    _cameraController = null;
    _isLiveMode = false;
    _isProcessingFrame = false;

    if (controller != null) {
      try {
        if (controller.value.isStreamingImages) {
          await controller.stopImageStream();
        }
      } catch (e) {
        debugPrint('Camera stream stop: $e');
      }

      try {
        await controller.dispose();
      } catch (_) {}
    }

    if (mounted) {
      setState(() {
        _isLiveMode = false;
      });
    }
  }

  // ---------------------------------------------------------
  // GALLERY IMAGE DETECTION
  // ---------------------------------------------------------

  Future<void> _detectImage() async {
    if (_selectedImage == null || _isDetecting) return;

    setState(() {
      _isDetecting = true;
      _isLoadingModel = !_service.isLoaded;
      _errorMessage = null;
      _detections = [];
      _hasCompletedDetection = false;
    });

    try {
      await _service.loadModel();

      if (!mounted) return;

      setState(() {
        _isLoadingModel = false;
      });

      final results = await _service.detectObjects(
        imageBytes: _selectedImage!,
      );

      if (!mounted) return;

      setState(() {
        _detections = results;
        _hasCompletedDetection = true;
        _isDetecting = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoadingModel = false;
        _isDetecting = false;
        _errorMessage = 'Detection error: $e';
      });
    }
  }

  // ---------------------------------------------------------
  // SAFETY CLASSIFICATION
  // ---------------------------------------------------------

  bool _isViolation(String label) {
    return const {
      'NO-Gloves',
      'NO-Goggles',
      'NO-Hardhat',
      'NO-Mask',
      'NO-Safety Vest',
      'Fall-Detected',
    }.contains(label);
  }

  bool _isPpe(String label) {
    return const {
      'Gloves',
      'Goggles',
      'Hardhat',
      'Mask',
      'Safety Vest',
    }.contains(label);
  }

  Color _detectionColor(String label) {
    if (_isViolation(label)) return Colors.red;
    if (_isPpe(label)) return Colors.green;
    return primaryColor;
  }

  // ---------------------------------------------------------
  // UI
  // ---------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final cameraReady = _cameraController != null &&
        _cameraController!.value.isInitialized;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F6FC),
      appBar: AppBar(
        backgroundColor: darkColor,
        foregroundColor: Colors.white,
        title: const Text(
          'AI Lab Safety & PPE Detection',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _header(),
              const SizedBox(height: 18),

              _cameraSection(cameraReady),

              const SizedBox(height: 16),

              if (_isLiveMode)
                _liveStatus()
              else
                _actionButtons(),

              if (!_isLiveMode && _selectedImage != null) ...[
                const SizedBox(height: 14),
                _detectButton(),
              ],

              if (_errorMessage != null) ...[
                const SizedBox(height: 14),
                _errorCard(),
              ],

              if (_isLiveMode || _hasCompletedDetection) ...[
                const SizedBox(height: 20),
                _results(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [darkColor, primaryColor],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.health_and_safety_rounded,
            color: Colors.white,
            size: 35,
          ),
          SizedBox(height: 12),
          Text(
            'Real-Time Laboratory Safety',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
          SizedBox(height: 7),
          Text(
            'Live camera se PPE aur visible safety violations ko AI ke zariye detect karein.',
            style: TextStyle(
              color: Colors.white70,
              height: 1.5,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _cameraSection(bool cameraReady) {
    if (cameraReady) {
      return Container(
        height: 430,
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CameraPreview(_cameraController!),

            if (_liveImageSize != null)
              CustomPaint(
                painter: _DetectionPainter(
                  detections: _detections,
                  imageSize: _liveImageSize!,
                ),
              ),

            Positioned(
              top: 12,
              left: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 7),
                    const Text(
                      'LIVE AI DETECTION',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Positioned(
              bottom: 12,
              left: 12,
              right: 12,
              child: Text(
                _isProcessingFrame
                    ? 'AI analyzing frame...'
                    : '${_detections.length} objects detected',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  shadows: [
                    Shadow(
                      color: Colors.black,
                      blurRadius: 5,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (_selectedImage != null) {
      return Container(
        height: 320,
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: FutureBuilder<Size>(
          future: _imageSizeFuture,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            return Stack(
              fit: StackFit.expand,
              children: [
                Image.memory(
                  _selectedImage!,
                  fit: BoxFit.contain,
                ),
                if (_hasCompletedDetection)
                  CustomPaint(
                    painter: _DetectionPainter(
                      detections: _detections,
                      imageSize: snapshot.data!,
                    ),
                  ),
              ],
            );
          },
        ),
      );
    }

    return Container(
      height: 260,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: primaryColor.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.videocam_outlined,
            size: 60,
            color: primaryColor,
          ),
          const SizedBox(height: 12),
          const Text(
            'Live Camera Ready',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: darkColor,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Start live camera ya gallery image select karein.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54),
          ),
        ],
      ),
    );
  }

  Widget _actionButtons() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton.icon(
            onPressed: _isCameraInitializing || _isLoadingModel
                ? null
                : _openLiveCamera,
            icon: _isCameraInitializing || _isLoadingModel
                ? const SizedBox(
              width: 19,
              height: 19,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2,
              ),
            )
                : const Icon(Icons.videocam_rounded),
            label: Text(
              _isLoadingModel
                  ? 'Loading AI Model...'
                  : _isCameraInitializing
                  ? 'Starting Camera...'
                  : 'Start Live PPE Detection',
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _isCameraInitializing ? null : _pickImage,
            icon: const Icon(Icons.photo_library_outlined),
            label: const Text('Choose Image from Gallery'),
          ),
        ),
      ],
    );
  }

  Widget _liveStatus() {
    final warnings =
    _detections.where((d) => _isViolation(d.label)).toList();

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: warnings.isEmpty
                ? Colors.green.shade50
                : Colors.red.shade50,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: warnings.isEmpty
                  ? Colors.green.shade200
                  : Colors.red.shade200,
            ),
          ),
          child: Row(
            children: [
              Icon(
                warnings.isEmpty
                    ? Icons.info_outline
                    : Icons.warning_amber_rounded,
                color: warnings.isEmpty
                    ? Colors.green.shade800
                    : Colors.red.shade800,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  warnings.isEmpty
                      ? 'No PPE violation detected in current frame.'
                      : 'Safety warning: ${warnings.map((d) => d.label).toSet().join(', ')}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: warnings.isEmpty
                        ? Colors.green.shade800
                        : Colors.red.shade800,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _stopCamera,
            icon: const Icon(Icons.stop_circle_outlined),
            label: const Text('Stop Live Camera'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  Widget _detectButton() {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton.icon(
        onPressed: _isDetecting ? null : _detectImage,
        icon: _isDetecting
            ? const SizedBox(
          height: 18,
          width: 18,
          child: CircularProgressIndicator(
            color: Colors.white,
            strokeWidth: 2,
          ),
        )
            : const Icon(Icons.auto_awesome),
        label: Text(
          _isLoadingModel
              ? 'Loading AI Model...'
              : _isDetecting
              ? 'Analyzing Image...'
              : 'Detect PPE & Safety',
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
        ),
      ),
    );
  }

  Widget _errorCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        _errorMessage!,
        style: TextStyle(color: Colors.red.shade800),
      ),
    );
  }

  Widget _results() {
    final violations =
    _detections.where((d) => _isViolation(d.label)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _isLiveMode ? 'Live Detection Results' : 'PPE & Safety Results',
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.bold,
            color: darkColor,
          ),
        ),
        const SizedBox(height: 12),

        if (_detections.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text(
              'No objects detected in the processed frame.',
              textAlign: TextAlign.center,
            ),
          )
        else
          ..._detections.map((detection) {
            final color = _detectionColor(detection.label);

            return Container(
              margin: const EdgeInsets.only(bottom: 9),
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: color.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _isViolation(detection.label)
                        ? Icons.warning_rounded
                        : Icons.verified_user_rounded,
                    color: color,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      detection.label,
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Text(
                    '${detection.confidencePercent.toStringAsFixed(1)}%',
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            );
          }),

        if (violations.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'No missing-PPE warning detected in the processed frame. This does not confirm complete laboratory safety compliance.',
              style: TextStyle(
                fontSize: 12,
                color: Colors.black54,
              ),
            ),
          ),
      ],
    );
  }

  @override
  void dispose() {
    final controller = _cameraController;
    _cameraController = null;

    if (controller != null) {
      if (controller.value.isStreamingImages) {
        controller.stopImageStream().catchError((_) {});
      }
      controller.dispose();
    }

    _service.dispose();
    super.dispose();
  }
}

// ---------------------------------------------------------
// DETECTION BOX PAINTER
// ---------------------------------------------------------

class _DetectionPainter extends CustomPainter {
  final List<SkillPilotDetection> detections;
  final Size imageSize;

  _DetectionPainter({
    required this.detections,
    required this.imageSize,
  });

  bool _isViolation(String label) {
    return const {
      'NO-Gloves',
      'NO-Goggles',
      'NO-Hardhat',
      'NO-Mask',
      'NO-Safety Vest',
      'Fall-Detected',
    }.contains(label);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (imageSize.width <= 0 || imageSize.height <= 0) return;

    final fitted = applyBoxFit(
      BoxFit.cover,
      imageSize,
      size,
    );

    final destination = Alignment.center.inscribe(
      fitted.destination,
      Offset.zero & size,
    );

    final scaleX = fitted.destination.width / imageSize.width;
    final scaleY = fitted.destination.height / imageSize.height;

    for (final detection in detections) {
      final warning = _isViolation(detection.label);

      final color = warning ? Colors.red : const Color(0xFF00C853);

      final original = detection.boundingBox;

      final rect = Rect.fromLTRB(
        destination.left + original.left * scaleX,
        destination.top + original.top * scaleY,
        destination.left + original.right * scaleX,
        destination.top + original.bottom * scaleY,
      );

      final boxPaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5;

      canvas.drawRect(rect, boxPaint);

      final textPainter = TextPainter(
        text: TextSpan(
          text:
          '${detection.label} ${detection.confidencePercent.toStringAsFixed(0)}%',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      );

      textPainter.layout(maxWidth: size.width);

      final labelTop =
      (rect.top - textPainter.height - 5).clamp(0.0, size.height);

      final labelRect = Rect.fromLTWH(
        rect.left.clamp(0.0, size.width),
        labelTop,
        textPainter.width + 10,
        textPainter.height + 6,
      );

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          labelRect,
          const Radius.circular(4),
        ),
        Paint()..color = warning ? Colors.red.shade800 : Colors.green.shade800,
      );

      textPainter.paint(
        canvas,
        Offset(labelRect.left + 5, labelRect.top + 3),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DetectionPainter oldDelegate) {
    return oldDelegate.detections != detections ||
        oldDelegate.imageSize != imageSize;
  }
}
