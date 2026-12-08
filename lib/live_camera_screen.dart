
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

class LiveCameraScreen extends StatefulWidget {
  final String categoryName;

  const LiveCameraScreen({
    super.key,
    required this.categoryName,
  });

  @override
  State<LiveCameraScreen> createState() => _LiveCameraScreenState();
}

class _LiveCameraScreenState extends State<LiveCameraScreen> {
  CameraController? _controller;

  bool _isLoading = true;
  bool _isRecording = false;

  String? _errorMessage;
  String? _recordedVideoPath;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();

      if (cameras.isEmpty) {
        throw Exception('No camera found on this device.');
      }

      final camera = cameras.firstWhere(
            (camera) =>
        camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        camera,
        ResolutionPreset.high,
        enableAudio: true,
      );

      await controller.initialize();

      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _controller = controller;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _startRecording() async {
    if (_controller == null ||
        !_controller!.value.isInitialized ||
        _isRecording) {
      return;
    }

    try {
      await _controller!.startVideoRecording();

      if (!mounted) return;

      setState(() {
        _isRecording = true;
        _recordedVideoPath = null;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Recording error: $e'),
        ),
      );
    }
  }

  Future<void> _stopRecording() async {
    if (_controller == null || !_isRecording) return;

    try {
      final video = await _controller!.stopVideoRecording();

      // Get permanent app storage directory.
      final appDirectory =
      await getApplicationDocumentsDirectory();

      // Create category-wise folders.
      final categoryFolderName = widget.categoryName
          .replaceAll(RegExp(r'[^\w\s-]'), '')
          .trim()
          .replaceAll(RegExp(r'\s+'), '_');

      final recordingsDirectory = Directory(
        '${appDirectory.path}/SkillPilotAI/recordings/$categoryFolderName',
      );

      if (!await recordingsDirectory.exists()) {
        await recordingsDirectory.create(
          recursive: true,
        );
      }

      // Generate unique video filename.
      final timestamp =
          DateTime.now().millisecondsSinceEpoch;

      final savedFile = File(
        '${recordingsDirectory.path}/practice_$timestamp.mp4',
      );

      // Copy recorded video into permanent app storage.
      await File(video.path).copy(savedFile.path);

      if (!mounted) return;

      setState(() {
        _isRecording = false;
        _recordedVideoPath = savedFile.path;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${widget.categoryName} video saved successfully!',
          ),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isRecording = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save video: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF10152F),
      appBar: AppBar(
        title: Text(
          '${widget.categoryName} Practice',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: const Color(0xFF25245A),
        foregroundColor: Colors.white,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: Colors.white,
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Camera Error:\n$_errorMessage',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    if (_controller == null ||
        !_controller!.value.isInitialized) {
      return const Center(
        child: Text(
          'Camera is not available.',
          style: TextStyle(color: Colors.white),
        ),
      );
    }

    return Column(
      children: [
        const SizedBox(height: 16),

        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _isRecording
                  ? Icons.fiber_manual_record
                  : Icons.camera_alt,
              color: _isRecording
                  ? Colors.red
                  : Colors.greenAccent,
              size: 16,
            ),
            const SizedBox(width: 8),
            Text(
              _isRecording
                  ? 'RECORDING IN PROGRESS'
                  : 'CAMERA READY',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
          ],
        ),

        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: CameraPreview(_controller!),
            ),
          ),
        ),

        ElevatedButton.icon(
          onPressed: _isRecording
              ? _stopRecording
              : _startRecording,
          icon: Icon(
            _isRecording
                ? Icons.stop_circle
                : Icons.fiber_manual_record,
          ),
          label: Text(
            _isRecording
                ? 'Stop Recording'
                : 'Start Recording',
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: _isRecording
                ? Colors.red
                : const Color(0xFF5147A8),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(
              horizontal: 30,
              vertical: 16,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),

        const SizedBox(height: 16),

        Text(
          'Practice category: ${widget.categoryName}',
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 14,
          ),
        ),

        if (_recordedVideoPath != null)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                const Icon(
                  Icons.check_circle,
                  color: Colors.greenAccent,
                  size: 25,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Video saved successfully!',
                  style: TextStyle(
                    color: Colors.greenAccent,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _recordedVideoPath!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),

        const SizedBox(height: 20),
      ],
    );
  }
}
