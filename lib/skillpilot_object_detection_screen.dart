
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'skillpilot_object_detection_service.dart';

class SkillPilotObjectDetectionScreen extends StatefulWidget {
  const SkillPilotObjectDetectionScreen({super.key});

  @override
  State<SkillPilotObjectDetectionScreen> createState() =>
      _SkillPilotObjectDetectionScreenState();
}

class _SkillPilotObjectDetectionScreenState
    extends State<SkillPilotObjectDetectionScreen> {
  final SkillPilotObjectDetectionService _detectionService =
      SkillPilotObjectDetectionService();

  Uint8List? _selectedImage;
  Future<Size>? _imageSizeFuture;

  List<SkillPilotDetection> _detections = [];

  CameraController? _cameraController;

  bool _isLoadingModel = false;
  bool _isDetecting = false;
  bool _isCameraInitializing = false;
  bool _hasCompletedDetection = false;

  String? _errorMessage;

  static const Color primaryColor = Color(0xFF5147A8);
  static const Color darkColor = Color(0xFF25245A);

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

  void _setSelectedImage(Uint8List bytes) {
    setState(() {
      _selectedImage = bytes;
      _imageSizeFuture = _getImageSize(bytes);
      _detections = [];
      _hasCompletedDetection = false;
      _errorMessage = null;
    });
  }

  // GALLERY IMAGE PICKER
  Future<void> _pickImage() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.image,
      );

      if (file == null) return;

      final bytes = await file.readAsBytes();

      if (bytes.isEmpty) {
        throw Exception('Image file empty hai.');
      }

      _setSelectedImage(bytes);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Image select karne mein problem: $e';
      });
    }
  }

  // OPEN CAMERA
  Future<void> _openCamera() async {
    if (_isCameraInitializing) return;

    setState(() {
      _isCameraInitializing = true;
      _errorMessage = null;
    });

    try {
      final cameras = await availableCameras();

      if (cameras.isEmpty) {
        throw Exception('Camera available nahi hai.');
      }

      final camera = cameras.firstWhere(
        (item) => item.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await controller.initialize();

      if (!mounted) {
        await controller.dispose();
        return;
      }

      await _stopCamera();

      setState(() {
        _cameraController = controller;
        _isCameraInitializing = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isCameraInitializing = false;
        _errorMessage = 'Camera open nahi ho saka: $e';
      });
    }
  }

  // CAPTURE IMAGE
  Future<void> _captureImage() async {
    final controller = _cameraController;

    if (controller == null || !controller.value.isInitialized) {
      return;
    }

    try {
      final picture = await controller.takePicture();
      final bytes = await picture.readAsBytes();

      await _stopCamera();

      if (!mounted) return;

      _setSelectedImage(bytes);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Photo capture nahi ho saki: $e';
      });
    }
  }

  // CLOSE CAMERA
  Future<void> _stopCamera() async {
    final controller = _cameraController;
    _cameraController = null;

    if (controller != null) {
      await controller.dispose();
    }

    if (mounted) {
      setState(() {});
    }
  }

  // YOLO OBJECT DETECTION
  Future<void> _detectObjects() async {
    if (_selectedImage == null || _isDetecting) return;

    setState(() {
      _isDetecting = true;
      _isLoadingModel = true;
      _hasCompletedDetection = false;
      _errorMessage = null;
      _detections = [];
    });

    try {
      if (!_detectionService.isLoaded) {
        await _detectionService.loadModel();
      }

      if (!mounted) return;

      setState(() {
        _isLoadingModel = false;
      });

      final results = await _detectionService.detectObjects(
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
        _hasCompletedDetection = false;
        _errorMessage = 'Detection error: $e';
      });
    }
  }

  // CLEAR IMAGE
  void _clearImage() {
    setState(() {
      _selectedImage = null;
      _imageSizeFuture = null;
      _detections = [];
      _hasCompletedDetection = false;
      _errorMessage = null;
    });
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _detectionService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cameraReady =
        _cameraController != null &&
        _cameraController!.value.isInitialized;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F6FC),
      appBar: AppBar(
        backgroundColor: darkColor,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'AI Object Detection',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 20),
              _buildImageSection(cameraReady),
              const SizedBox(height: 18),
              _buildImageButtons(cameraReady),
              const SizedBox(height: 14),
              _buildDetectButton(),
              if (_errorMessage != null) ...[
                const SizedBox(height: 16),
                _buildError(),
              ],
              if (_hasCompletedDetection) ...[
                const SizedBox(height: 24),
                _buildResults(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [darkColor, primaryColor],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.center_focus_strong_rounded,
            color: Colors.white,
            size: 34,
          ),
          SizedBox(height: 12),
          Text(
            'SkillPilot AI Vision',
            style: TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 7),
          Text(
            'Capture ya upload an image. AI objects identify karega aur unki location show karega.',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageSection(bool cameraReady) {
    if (cameraReady) {
      return Container(
        width: double.infinity,
        height: 320,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            Positioned.fill(
              child: CameraPreview(_cameraController!),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: FloatingActionButton.large(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                onPressed: _captureImage,
                child: const Icon(Icons.camera_alt_rounded, size: 30),
              ),
            ),
          ],
        ),
      );
    }

    if (_selectedImage != null) {
      return Container(
        width: double.infinity,
        height: 320,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.black12),
        ),
        child: FutureBuilder<Size>(
          future: _imageSizeFuture,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(color: primaryColor),
              );
            }

            return Stack(
              fit: StackFit.expand,
              children: [
                Image.memory(
                  _selectedImage!,
                  fit: BoxFit.contain,
                ),
                if (_hasCompletedDetection && _detections.isNotEmpty)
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
      width: double.infinity,
      height: 280,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: primaryColor.withValues(alpha: 0.25),
          width: 1.5,
        ),
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.add_photo_alternate_outlined,
            size: 58,
            color: primaryColor,
          ),
          SizedBox(height: 14),
          Text(
            'No Image Selected',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: darkColor,
            ),
          ),
          SizedBox(height: 7),
          Text(
            'Camera se photo capture karein\nya gallery se image upload karein.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.black54,
              height: 1.5,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageButtons(bool cameraReady) {
    if (cameraReady) {
      return SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: _stopCamera,
          icon: const Icon(Icons.close),
          label: const Text('Close Camera'),
        ),
      );
    }

    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _isCameraInitializing ? null : _openCamera,
            icon: _isCameraInitializing
                ? const SizedBox(
                    width: 17,
                    height: 17,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.camera_alt_outlined),
            label: const Text('Camera'),
            style: OutlinedButton.styleFrom(
              foregroundColor: primaryColor,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _pickImage,
            icon: const Icon(Icons.photo_library_outlined),
            label: const Text('Gallery'),
            style: OutlinedButton.styleFrom(
              foregroundColor: primaryColor,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDetectButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton.icon(
        onPressed: _selectedImage == null || _isDetecting
            ? null
            : _detectObjects,
        icon: _isDetecting
            ? const SizedBox(
                width: 19,
                height: 19,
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
                  ? 'Detecting Objects...'
                  : 'Detect Objects',
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          disabledBackgroundColor: Colors.grey.shade400,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  Widget _buildError() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, color: Colors.red.shade700),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _errorMessage!,
              style: TextStyle(
                color: Colors.red.shade800,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResults() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Detection Results',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: darkColor,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${_detections.length} found',
                style: const TextStyle(
                  color: primaryColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (_detections.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Column(
              children: [
                Icon(Icons.search_off_rounded, size: 40, color: Colors.grey),
                SizedBox(height: 10),
                Text(
                  'No objects detected',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Is image mein model ko koi object confidently identify nahi hua.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.black54,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          )
        else
          ..._detections.asMap().entries.map((entry) {
            final index = entry.key;
            final detection = entry.value;

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.black12),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${index + 1}',
                      style: const TextStyle(
                        color: primaryColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          detection.label.replaceAll('_', ' '),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: darkColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Class ID: ${detection.classIndex}',
                          style: const TextStyle(
                            color: Colors.black54,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${detection.confidencePercent.toStringAsFixed(1)}%',
                    style: const TextStyle(
                      color: primaryColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            );
          }),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _clearImage,
            icon: const Icon(Icons.refresh),
            label: const Text('Try Another Image'),
          ),
        ),
      ],
    );
  }
}

class _DetectionPainter extends CustomPainter {
  final List<SkillPilotDetection> detections;
  final Size imageSize;

  _DetectionPainter({
    required this.detections,
    required this.imageSize,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (imageSize.width <= 0 || imageSize.height <= 0) return;

    final fitted = applyBoxFit(BoxFit.contain, imageSize, size);

    final destination = Alignment.center.inscribe(
      fitted.destination,
      Offset.zero & size,
    );

    final scaleX = destination.width / imageSize.width;
    final scaleY = destination.height / imageSize.height;

    final boxPaint = Paint()
      ..color = const Color(0xFF00C853)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    final backgroundPaint = Paint()
      ..color = const Color(0xDD00A344);

    for (final detection in detections) {
      final original = detection.boundingBox;

      final rect = Rect.fromLTRB(
        destination.left + original.left * scaleX,
        destination.top + original.top * scaleY,
        destination.left + original.right * scaleX,
        destination.top + original.bottom * scaleY,
      );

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

      final labelTop = (rect.top - textPainter.height - 5)
          .clamp(0.0, size.height);

      final labelRect = Rect.fromLTWH(
        rect.left,
        labelTop,
        textPainter.width + 10,
        textPainter.height + 6,
      );

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          labelRect,
          const Radius.circular(4),
        ),
        backgroundPaint,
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
