
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

class AICameraPracticeScreen extends StatefulWidget {
  final String categoryName;

  const AICameraPracticeScreen({
    super.key,
    this.categoryName = 'Gardening',
  });

  @override
  State<AICameraPracticeScreen> createState() =>
      _AICameraPracticeScreenState();
}

class _AICameraPracticeScreenState
    extends State<AICameraPracticeScreen> {
  CameraController? controller;
  List<CameraDescription> cameras = [];

  bool isInitializing = true;
  bool isRecording = false;
  bool isTakingPhoto = false;
  bool isAnalyzing = false;
  bool flashOn = false;
  String? lastPhotoPath;

  String status = 'Initializing camera...';

  @override
  void initState() {
    super.initState();
    initializeCamera();
  }

  Future<void> initializeCamera() async {
    try {
      cameras = await availableCameras();

      if (cameras.isEmpty) {
        throw Exception('No camera found on this device.');
      }

      await setupCamera(cameras.first);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isInitializing = false;
        status = 'Camera error: $e';
      });
    }
  }

  Future<void> setupCamera(CameraDescription camera) async {
    final oldController = controller;
    controller = null;

    if (oldController != null) {
      await oldController.dispose();
    }

    final newController = CameraController(
      camera,
      ResolutionPreset.high,
      enableAudio: true,
    );

    controller = newController;
    await newController.initialize();

    if (!mounted) return;

    setState(() {
      isInitializing = false;
      status = 'Camera ready';
    });
  }

  Future<Directory> getCategoryDirectory(String folder) async {
    final appDirectory = await getApplicationDocumentsDirectory();

    final safeCategory = widget.categoryName.replaceAll(
      RegExp(r'[<>:"/\\|?*]'),
      '_',
    );

    final directory = Directory(
      '${appDirectory.path}${Platform.pathSeparator}'
          'SkillPilotAI${Platform.pathSeparator}'
          '$folder${Platform.pathSeparator}'
          '$safeCategory',
    );

    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }

    return directory;
  }

  Future<String> saveCapturedFile(
      XFile capturedFile,
      String folder,
      String prefix,
      String defaultExtension,
      ) async {
    final directory = await getCategoryDirectory(folder);

    final extension = capturedFile.name.contains('.')
        ? capturedFile.name.split('.').last
        : defaultExtension;

    final timestamp = DateTime.now().millisecondsSinceEpoch;

    final fileName = '${prefix}_$timestamp.$extension';

    final destination = File(
      '${directory.path}${Platform.pathSeparator}$fileName',
    );

    await File(capturedFile.path).copy(destination.path);

    return destination.path;
  }

  Future<void> switchCamera() async {
    if (cameras.length < 2 || isRecording || isInitializing) return;

    final currentCamera = controller?.description;

    final newCamera = cameras.firstWhere(
          (camera) =>
      camera.lensDirection != currentCamera?.lensDirection,
      orElse: () => cameras.first,
    );

    setState(() {
      isInitializing = true;
      status = 'Switching camera...';
    });

    try {
      await setupCamera(newCamera);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isInitializing = false;
        status = 'Unable to switch camera: $e';
      });
    }
  }

  Future<void> takePhoto() async {
    if (controller == null ||
        !controller!.value.isInitialized ||
        isTakingPhoto ||
        isRecording) {
      return;
    }

    try {
      setState(() {
        isTakingPhoto = true;
        status = 'Capturing and saving photo...';
      });

      final photo = await controller!.takePicture();

      final savedPath = await saveCapturedFile(
        photo,
        'photos',
        'photo',
        'jpg',
      );

      if (!mounted) return;

      setState(() {
        lastPhotoPath = savedPath;
        isTakingPhoto = false;
        status = 'Photo saved successfully!';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Photo saved in ${widget.categoryName} photos!',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isTakingPhoto = false;
        status = 'Photo saving failed: $e';
      });
    }
  }

  Future<void> startRecording() async {
    if (controller == null ||
        !controller!.value.isInitialized ||
        isRecording ||
        isTakingPhoto) {
      return;
    }

    try {
      await controller!.startVideoRecording();

      if (!mounted) return;

      setState(() {
        isRecording = true;
        status = 'Recording in progress...';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        status = 'Unable to start recording: $e';
      });
    }
  }

  Future<void> stopRecording() async {
    if (controller == null || !isRecording) return;

    try {
      final video = await controller!.stopVideoRecording();

      if (!mounted) return;

      setState(() {
        isRecording = false;
        status = 'Saving video...';
      });

      await saveCapturedFile(
        video,
        'recordings',
        'practice',
        'mp4',
      );

      if (!mounted) return;

      setState(() {
        status = 'Video saved successfully!';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Video saved in ${widget.categoryName} recordings!',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isRecording = false;
        status = 'Video saving failed: $e';
      });
    }
  }

  Future<void> toggleFlash() async {
    try {
      await controller?.setFlashMode(flashOn ? FlashMode.off : FlashMode.torch);
      if (mounted) setState(() => flashOn = !flashOn);
    } catch (_) {
      if (mounted) setState(() => status = 'Flash not available');
    }
  }

  String get skillHint {
    final n = widget.categoryName.toLowerCase();
    if (n.contains('cook')) {
      return 'Judge the dish or kitchen technique: doneness, colour, plating, '
          'cutting, hygiene and kitchen safety.';
    }
    if (n.contains('garden')) {
      return 'Judge the plant or gardening work: plant health, leaf colour, '
          'soil, watering, pests, spacing and tool safety.';
    }
    if (n.contains('lab')) {
      return 'Judge the lab setup: apparatus arrangement, labelling, safety '
          'gear (gloves, goggles, coat) and good lab practice.';
    }
    if (n.contains('art')) {
      return 'Judge the artwork or craft: composition, colours, shading, '
          'neatness and creativity.';
    }
    return '';
  }

  Future<void> getFeedback() async {
    final path = lastPhotoPath;
    if (path == null || isAnalyzing) return;

    setState(() {
      isAnalyzing = true;
      status = 'Cortex is checking your work...';
    });

    String answer;
    try {
      final model = FirebaseAI.googleAI()
          .generativeModel(model: 'gemini-3.5-flash-lite');
      final bytes = await File(path).readAsBytes();
      final response = await model.generateContent([
        Content.multi([
          TextPart(
              'You are Cortex, a practical skills tutor. The learner is '
                  'practising ${widget.categoryName}. $skillHint In plain text '
                  'without markdown, say what you see, one thing done well, one '
                  'thing to improve and any safety tip. If unsure, say so.'),
          InlineDataPart('image/jpeg', bytes),
        ]),
      ]);
      answer = response.text ?? 'No feedback received.';
    } catch (e) {
      debugPrint('Photo feedback failed: $e');
      answer = 'Could not get feedback. Please check your internet.';
    }

    if (!mounted) return;
    setState(() {
      isAnalyzing = false;
      status = 'Camera ready';
    });

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => ConstrainedBox(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * .7),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 30),
          child: SelectableText(answer,
              style: const TextStyle(fontSize: 15, height: 1.5)),
        ),
      ),
    );
  }

  @override
  void dispose() {
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E2A4A),
      appBar: AppBar(
        title: const Text(
          'AI Camera',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF1E2A4A),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Flash',
            onPressed: isInitializing ? null : toggleFlash,
            icon: Icon(flashOn ? Icons.flash_on : Icons.flash_off),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.all(14),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(24),
              ),
              child: isInitializing
                  ? const Center(
                child: CircularProgressIndicator(
                  color: Colors.white,
                ),
              )
                  : controller != null &&
                  controller!.value.isInitialized
                  ? CameraPreview(controller!)
                  : Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    status,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(28),
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(
                      isRecording
                          ? Icons.fiber_manual_record
                          : Icons.circle,
                      color: isRecording
                          ? Colors.red
                          : const Color(0xFF35A66A),
                      size: 12,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        status,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF1E2A4A),
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 25),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton(
                      onPressed: isInitializing || isRecording
                          ? null
                          : switchCamera,
                      icon: const Icon(
                        Icons.flip_camera_ios_rounded,
                      ),
                      iconSize: 29,
                      color: const Color(0xFF2F6FEB),
                    ),
                    GestureDetector(
                      onTap: isInitializing ||
                          isTakingPhoto ||
                          isRecording
                          ? null
                          : takePhoto,
                      child: Container(
                        height: 72,
                        width: 72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFF2F6FEB),
                            width: 4,
                          ),
                        ),
                        child: Center(
                          child: Container(
                            height: 52,
                            width: 52,
                            decoration: const BoxDecoration(
                              color: Color(0xFF2F6FEB),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: isInitializing || isTakingPhoto
                          ? null
                          : isRecording
                          ? stopRecording
                          : startRecording,
                      icon: Icon(
                        isRecording
                            ? Icons.stop_circle_rounded
                            : Icons.videocam_rounded,
                      ),
                      iconSize: 31,
                      color: isRecording
                          ? Colors.red
                          : const Color(0xFF2F6FEB),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (lastPhotoPath != null)
                  FilledButton.icon(
                    onPressed: isAnalyzing ? null : getFeedback,
                    icon: isAnalyzing
                        ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                        : const Icon(Icons.auto_awesome_rounded),
                    label: const Text('Get AI Feedback'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
