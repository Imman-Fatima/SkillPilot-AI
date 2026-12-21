
import 'dart:async';

import 'package:camera/camera.dart';
import 'package:image/image.dart' as img;
import 'package:mediapipe_vision/mediapipe_vision.dart';
import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'camera_frame_converter.dart';
import 'skillpilot_object_detection_service.dart' as object_ai;

import 'live_training_engine.dart';
import 'skill_data.dart';
import 'training_history_service.dart';

class LiveTrainingScreen extends StatefulWidget {
  final String categoryName;

  const LiveTrainingScreen({
    super.key,
    required this.categoryName,
  });

  @override
  State<LiveTrainingScreen> createState() =>
      _LiveTrainingScreenState();
}

class _LiveTrainingScreenState extends State<LiveTrainingScreen> {
  CameraController? _cameraController;
  LiveTrainingEngine? _engine;

  List<CameraDescription> _cameras = [];

  bool _loading = true;
  String _cameraStatus = 'Initializing camera...';

  bool _historySaved = false;
  bool _savingHistory = false;

  final object_ai.SkillPilotObjectDetectionService _objectAi =
      object_ai.SkillPilotObjectDetectionService();

  List<object_ai.SkillPilotDetection> _detections = [];
  bool _isProcessingFrame = false;
  DateTime _lastDetectionTime = DateTime.fromMillisecondsSinceEpoch(0);
  String _aiStatus = 'Loading AI model...';

  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();
  bool _speechAvailable = false;
  bool _isListening = false;
  bool _handlingVoiceCommand = false;
  String _voiceStatus = 'Voice control is ready to initialize';

  GestureRecognizer? _gestureRecognizer;
  StreamSubscription<GestureRecognizerResult>? _gestureSubscription;
  bool _gestureReady = false;
  bool _isProcessingGesture = false;
  bool _isTrainingPaused = false;
  DateTime _lastGestureFrameTime = DateTime.fromMillisecondsSinceEpoch(0);
  String _lastRecognizedGesture = '';
  int _lastGestureTimestamp = 0;
  String _gestureStatus = 'Initializing hand gestures...';

  List<Lesson> get _lessons =>
      lessonsByCategory[widget.categoryName] ?? [];
  void _handleGestureResult(GestureRecognizerResult result) {
    if (!mounted) return;

    final category = result.gestures.isNotEmpty &&
        result.gestures.first.isNotEmpty
        ? result.gestures.first.first
        : null;

    final gesture = category?.categoryName ?? 'None';
    final score = category?.score ?? 0.0;

    if (score < 0.65 || gesture == 'None') {
      _lastRecognizedGesture = '';
      return;
    }

    if (gesture == _lastRecognizedGesture) return;

    _lastRecognizedGesture = gesture;

    if (gesture == 'Open_Palm') {
      setState(() {
        _isTrainingPaused = true;
        _gestureStatus = 'Open Palm • Training paused';
      });
    } else if (gesture == 'Closed_Fist') {
      setState(() {
        _isTrainingPaused = false;
        _gestureStatus = 'Closed Fist • Training resumed';
      });
    } else if (gesture == 'Thumb_Up') {
      if (!_isTrainingPaused) {
        setState(() {
          _gestureStatus = 'Thumbs Up • Completing step';
        });
        _completeStep();
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _initializeTraining();
    _initializeVoice();
    _initializeGestureRecognizer();
  }
  Future<void> _initializeGestureRecognizer() async {
    try {
      final recognizer = await GestureRecognizer.create(
        GestureRecognizerOptions(
          model: VisionModels.gestureRecognizer,
          runningMode: RunningMode.liveStream,
          numHands: 1,
        ),
      );

      _gestureSubscription = recognizer.results.listen(
        _handleGestureResult,
        onError: (error) {
          if (!mounted) return;
          setState(() {
            _gestureStatus = 'Gesture error: $error';
          });
        },
      );

      if (!mounted) {
        await recognizer.dispose();
        return;
      }

      _gestureRecognizer = recognizer;

      setState(() {
        _gestureReady = true;
        _gestureStatus = 'Hand gestures ready';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _gestureReady = false;
        _gestureStatus = 'Gesture initialization failed: $e';
      });
    }
  }

  Future<void> _initializeVoice() async {
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.48);
      await _tts.setPitch(1.0);

      final available = await _speech.initialize(
        onStatus: (status) {
          if (!mounted) return;
          setState(() {
            _isListening = status == 'listening';
            if (status == 'done' || status == 'notListening') {
              _isListening = false;
            }
          });
        },
        onError: (error) {
          if (!mounted) return;
          setState(() {
            _isListening = false;
            _voiceStatus = 'Voice error: ${error.errorMsg}';
          });
        },
      );

      if (!mounted) return;
      setState(() {
        _speechAvailable = available;
        _voiceStatus = available
            ? 'Voice control ready'
            : 'Speech recognition unavailable';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _voiceStatus = 'Voice initialization failed';
      });
    }
  }

  Future<void> _startVoiceListening() async {
    if (!_speechAvailable || _isListening) return;

    try {
      await _tts.stop();
      await _speech.listen(
        onResult: (result) {
          if (result.finalResult && !_handlingVoiceCommand) {
            _handleVoiceCommand(result.recognizedWords);
          }
        },
        listenFor: const Duration(seconds: 25),
        pauseFor: const Duration(seconds: 3),
      );

      if (!mounted) return;
      setState(() {
        _voiceStatus = 'Listening... say a command';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _voiceStatus = 'Could not start microphone';
      });
    }
  }

  Future<void> _stopVoiceListening() async {
    await _speech.stop();
    if (!mounted) return;
    setState(() {
      _isListening = false;
      _voiceStatus = 'Voice listening stopped';
    });
  }

  Future<void> _handleVoiceCommand(String spokenText) async {
    if (_handlingVoiceCommand) return;
    _handlingVoiceCommand = true;

    final command = spokenText.toLowerCase().trim();
    await _speech.stop();

    if (!mounted) {
      _handlingVoiceCommand = false;
      return;
    }

    setState(() {
      _isListening = false;
      _voiceStatus = 'Command: $spokenText';
    });

    try {
      if (command.contains('complete step') ||
          command.contains('mark complete') ||
          command == 'complete') {
        await _completeStep();
      } else if (command.contains('skip step') ||
          command == 'skip') {
        await _skipStep();
      } else if (command.contains('mark mistake') ||
          command.contains('report mistake')) {
        _markMistake();
      } else if (command.contains('repeat instruction') ||
          command.contains('repeat step') ||
          command == 'repeat') {
        await _speakCurrentStep();
      } else if (command.contains('stop listening')) {
        await _stopVoiceListening();
      } else {
        if (mounted) {
          setState(() {
            _voiceStatus = 'Command not recognized. Try again.';
          });
        }
      }
    } finally {
      _handlingVoiceCommand = false;
    }
  }

  Future<void> _speakCurrentStep() async {
    final engine = _engine;
    if (engine == null || engine.isFinished || engine.currentStep == null) {
      return;
    }

    await _speech.stop();
    await _tts.speak(engine.currentStep!);

    if (!mounted) return;
    setState(() {
      _voiceStatus = 'Speaking current instruction';
    });
  }

  Widget _buildVoiceControls(LiveTrainingEngine engine) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E4F0)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.record_voice_over_rounded,
                color: Color(0xFF5147A8),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Voice Assistant',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                tooltip: 'Read current instruction',
                onPressed: engine.isFinished ? null : _speakCurrentStep,
                icon: const Icon(
                  Icons.volume_up_rounded,
                  color: Color(0xFF5147A8),
                ),
              ),
            ],
          ),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: !_speechAvailable
                  ? null
                  : (_isListening
                      ? _stopVoiceListening
                      : _startVoiceListening),
              icon: Icon(
                _isListening ? Icons.mic_off_rounded : Icons.mic_rounded,
              ),
              label: Text(
                _isListening ? 'Stop Listening' : 'Start Voice Commands',
              ),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF5147A8),
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            _voiceStatus,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, color: Colors.black54),
          ),
          const SizedBox(height: 3),
          const Text(
            'Commands: Complete step, Skip step, Mark mistake, Repeat instruction',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 10, color: Colors.black54),
          ),
        ],
      ),
    );
  }

  Future<void> _initializeTraining() async {
    try {
      final lessons = _lessons;

      if (lessons.isEmpty) {
        throw Exception('No lessons available for this category.');
      }

      _engine = LiveTrainingEngine(
        categoryName: widget.categoryName,
      );

      _cameras = await availableCameras();

      if (_cameras.isEmpty) {
        throw Exception('No camera found.');
      }

      final camera = _cameras.firstWhere(
            (item) =>
        item.lensDirection == CameraLensDirection.back,
        orElse: () => _cameras.first,
      );

      final controller = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );

      await controller.initialize();
      await _objectAi.loadModel();

      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _cameraController = controller;
        _cameraStatus = 'Camera ready';
        _aiStatus = 'AI camera is ready';
        _loading = false;
      });

      await controller.startImageStream(_processCameraFrame);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _cameraStatus = 'Camera error: $e';
        _loading = false;
      });
    }
  }
  Future<void> _processGestureFrame(CameraImage frame) async {
    if (!mounted ||
        !_gestureReady ||
        _gestureRecognizer == null ||
        _isProcessingGesture ||
        DateTime.now().difference(_lastGestureFrameTime).inMilliseconds < 450) {
      return;
    }

    _isProcessingGesture = true;
    _lastGestureFrameTime = DateTime.now();

    try {
      final jpegBytes = convertCameraFrame(frame);
      final decoded = img.decodeImage(jpegBytes);

      if (decoded == null) return;

      final visionImage = VisionImage.fromPixels(
        pixels: decoded.getBytes(order: img.ChannelOrder.rgba),
        width: decoded.width,
        height: decoded.height,
        format: VisionPixelFormat.rgba,
      );

      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final safeTimestamp = timestamp > _lastGestureTimestamp
          ? timestamp
          : _lastGestureTimestamp + 1;

      _lastGestureTimestamp = safeTimestamp;

      _gestureRecognizer!.recognizeAsync(
        visionImage,
        timestampMilliseconds: safeTimestamp,
        rotationDegrees:
        _cameraController?.description.sensorOrientation ?? 0,
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _gestureStatus = 'Gesture processing error: $e';
        });
      }
    } finally {
      _isProcessingGesture = false;
    }
  }
  Future<void> _processCameraFrame(CameraImage frame) async {
    _processGestureFrame(frame);
    if (!mounted ||
        _isProcessingFrame ||
        !_objectAi.isLoaded ||
        DateTime.now().difference(_lastDetectionTime).inMilliseconds < 800) {
      return;
    }

    _isProcessingFrame = true;
    _lastDetectionTime = DateTime.now();

    try {
      final imageBytes = convertCameraFrame(frame);
      final results = await _objectAi.detectObjects(
        imageBytes: imageBytes,
      );

      if (!mounted) return;

      setState(() {
        _detections = results;
        _aiStatus = results.isEmpty
            ? 'AI active � No objects detected'
            : 'AI detected ${results.length} object(s)';
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _aiStatus = 'AI detection issue: $e';
        });
      }
    } finally {
      _isProcessingFrame = false;
    }
  }

  Future<void> _completeStep() async {
    final engine = _engine;
    if (engine == null || engine.isFinished || _isTrainingPaused) return;

    setState(() {
      engine.verifyAction(actionVerified: true);
    });

    await _saveTrainingIfFinished();
  }

  void _markMistake() {
    final engine = _engine;
    if (engine == null || engine.isFinished || _isTrainingPaused) return;

    setState(() {
      engine.verifyAction(actionVerified: false);
    });
  }

  Future<void> _skipStep() async {
    final engine = _engine;
    if (engine == null || engine.isFinished || _isTrainingPaused) return;

    setState(() {
      engine.skipCurrentStep();
    });

    await _saveTrainingIfFinished();
  }

  Future<void> _saveTrainingIfFinished() async {
    final engine = _engine;

    if (engine == null ||
        !engine.isFinished ||
        _historySaved ||
        _savingHistory) {
      return;
    }

    _savingHistory = true;

    try {
      await TrainingHistoryService.saveTraining(
        category: widget.categoryName,
        lessonTitle: engine.lesson.title,
        totalSteps: engine.totalSteps,
        completedSteps: engine.completedSteps,
        skippedSteps: engine.skippedSteps,
        mistakes: engine.mistakeCount,
        score: engine.progressPercent,
      );

      _historySaved = true;

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Training saved to history!'),
            backgroundColor: Colors.green,
          ),
        );

        setState(() {});
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not save training: $e'),
          ),
        );
      }
    } finally {
      _savingHistory = false;
    }
  }

  void _resetTraining() {
    setState(() {
      _engine?.reset();
      _historySaved = false;
    });
  }

  void _selectLesson(String? lessonId) {
    if (lessonId == null) return;

    setState(() {
      _engine = LiveTrainingEngine(
        categoryName: widget.categoryName,
        lessonId: lessonId,
      );

      _historySaved = false;
    });
  }

  @override
  void dispose() {
    _speech.cancel();
    _tts.stop();
    _cameraController?.dispose();
    _gestureSubscription?.cancel();
    _gestureRecognizer?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final engine = _engine;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FC),
      appBar: AppBar(
        title: const Text(
          'Live AI Training',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF25245A),
        foregroundColor: Colors.white,
      ),
      body: engine == null
          ? Center(
        child: _loading
            ? const CircularProgressIndicator()
            : Text(_cameraStatus),
      )
          : SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildCategoryHeader(),
                  const SizedBox(height: 14),
                  _buildCamera(),
                  const SizedBox(height: 16),
                  _buildLessonSelector(engine),
                  const SizedBox(height: 16),
                  _buildProgress(engine),
                  const SizedBox(height: 16),
                  _buildCurrentStep(engine),
                  const SizedBox(height: 16),
                  _buildControls(engine),
                  const SizedBox(height: 16),
                  _buildReport(engine),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF25245A),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.psychology_rounded,
            color: Colors.white,
            size: 34,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.categoryName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text(
                  'Practical Skills Training',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.circle,
            color: Colors.greenAccent,
            size: 11,
          ),
        ],
      ),
    );
  }

  Widget _buildCamera() {
    final controller = _cameraController;

    return Container(
      height: 230,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(20),
      ),
      child: controller != null &&
          controller.value.isInitialized
          ? Stack(
        fit: StackFit.expand,
        children: [
          CameraPreview(controller),
        Positioned(
          left: 10,
          right: 10,
          bottom: 10,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _aiStatus,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (_detections.isNotEmpty)
                  Text(
                    _detections
                        .take(4)
                        .map((d) =>
                            '${d.label} ${d.confidencePercent.toStringAsFixed(0)}%')
                        .join('  �  '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                    ),
                  ),
              ],
            ),
          ),
        ),
          Positioned(
            left: 12,
            top: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 7,
              ),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'LIVE CAMERA',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                ),
              ),
            ),
          ),
        ],
      )
          : Center(
        child: Text(
          _cameraStatus,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white),
        ),
      ),
    );
  }

  Widget _buildLessonSelector(LiveTrainingEngine engine) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'SELECT PRACTICAL LESSON',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF25245A),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: engine.lesson.id,
            isExpanded: true,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
            ),
            items: _lessons.map((lesson) {
              return DropdownMenuItem(
                value: lesson.id,
                child: Text(
                  lesson.title,
                  overflow: TextOverflow.ellipsis,
                ),
              );
            }).toList(),
            onChanged: _selectLesson,
          ),
          const SizedBox(height: 8),
          Text(
            '${engine.lesson.level} • ${engine.lesson.minutes} minutes',
            style: const TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildProgress(LiveTrainingEngine engine) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Training Progress',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              Text(
                '${engine.progressPercent}%',
                style: const TextStyle(
                  color: Color(0xFF5147A8),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: engine.totalSteps == 0
                ? 0
                : engine.completedSteps / engine.totalSteps,
            minHeight: 9,
            borderRadius: BorderRadius.circular(10),
            backgroundColor: Colors.grey.shade200,
            color: const Color(0xFF5147A8),
          ),
          const SizedBox(height: 12),
          Text(
            '${engine.completedSteps}/${engine.totalSteps} steps completed  •  ${engine.mistakeCount} mistakes',
            style: const TextStyle(color: Colors.black54),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentStep(LiveTrainingEngine engine) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'CURRENT PRACTICAL STEP',
            style: TextStyle(
              color: Color(0xFF5147A8),
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          if (engine.isFinished)
            const Text(
              'Training completed!',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            )
          else ...[
            Text(
              'Step ${engine.currentStepIndex + 1}',
              style: const TextStyle(
                color: Colors.grey,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              engine.currentStep!,
              style: const TextStyle(
                fontSize: 17,
                height: 1.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (engine.nextStep != null) ...[
              const SizedBox(height: 18),
              const Text(
                'NEXT STEP',
                style: TextStyle(
                  color: Colors.grey,
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                engine.nextStep!,
                style: const TextStyle(
                  color: Colors.black54,
                  height: 1.4,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
  Widget _buildGestureControls() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E3F5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.back_hand_rounded, color: Color(0xFF5147A8)),
              SizedBox(width: 9),
              Text(
                'Hand Gesture Control',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                _gestureReady ? Icons.check_circle : Icons.hourglass_top,
                color: _gestureReady ? Colors.green : Colors.orange,
                size: 18,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  _gestureStatus,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
            ],
          ),
          const Divider(height: 22),
          const Text('✋  Open Palm — Pause Training'),
          const SizedBox(height: 7),
          const Text('✊  Closed Fist — Resume Training'),
          const SizedBox(height: 7),
          const Text('👍  Thumbs Up — Complete Current Step'),
        ],
      ),
    );
  }
  Widget _buildControls(LiveTrainingEngine engine) {
    return Column(
      children: [
        _buildGestureControls(),
        const SizedBox(height: 12),
        _buildVoiceControls(engine),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: (engine.isFinished || _isTrainingPaused)
                ? null
                : _completeStep,
            icon: const Icon(Icons.check_circle),
            label: const Text('Mark Step Completed'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF5147A8),
              padding: const EdgeInsets.all(15),
            ),
          ),
        ),
        const SizedBox(height: 9),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: engine.isFinished ? null : _markMistake,
                icon: const Icon(Icons.warning_amber_rounded),
                label: const Text('Mark Mistake'),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: engine.isFinished ? null : _skipStep,
                icon: const Icon(Icons.skip_next),
                label: const Text('Skip Step'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        TextButton.icon(
          onPressed: _resetTraining,
          icon: const Icon(Icons.refresh),
          label: const Text('Restart Training'),
        ),
        const Text(
          'Step completion is manual. Live AI action verification is not connected yet.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.deepOrange,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _buildReport(LiveTrainingEngine engine) {
    if (!engine.isFinished) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          const Icon(
            Icons.emoji_events_rounded,
            color: Color(0xFFDBA72C),
            size: 45,
          ),
          const SizedBox(height: 8),
          const Text(
            'Practice Report',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text('Completed: ${engine.completedSteps}'),
          Text('Skipped: ${engine.skippedSteps}'),
          Text('Mistakes: ${engine.mistakeCount}'),
          Text('Completion: ${engine.progressPercent}%'),
          const SizedBox(height: 8),
          Text(
            engine.isSuccessful
                ? 'All steps completed!'
                : 'Practice needs improvement.',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF5147A8),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _historySaved
                ? 'Saved to Training History'
                : _savingHistory
                ? 'Saving training...'
                : 'Preparing training record...',
            style: TextStyle(
              color: _historySaved ? Colors.green : Colors.grey,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }
}



