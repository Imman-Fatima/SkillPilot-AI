
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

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

  List<Lesson> get _lessons =>
      lessonsByCategory[widget.categoryName] ?? [];

  @override
  void initState() {
    super.initState();
    _initializeTraining();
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
      );

      await controller.initialize();

      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _cameraController = controller;
        _cameraStatus = 'Camera ready';
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _cameraStatus = 'Camera error: $e';
        _loading = false;
      });
    }
  }

  Future<void> _completeStep() async {
    final engine = _engine;
    if (engine == null || engine.isFinished) return;

    setState(() {
      engine.verifyAction(actionVerified: true);
    });

    await _saveTrainingIfFinished();
  }

  void _markMistake() {
    final engine = _engine;
    if (engine == null || engine.isFinished) return;

    setState(() {
      engine.verifyAction(actionVerified: false);
    });
  }

  Future<void> _skipStep() async {
    final engine = _engine;
    if (engine == null || engine.isFinished) return;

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
    _cameraController?.dispose();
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

  Widget _buildControls(LiveTrainingEngine engine) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: engine.isFinished ? null : _completeStep,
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
