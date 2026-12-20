
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_litert/flutter_litert.dart';

class SkillPilotDetection {
  final String label;
  final int classIndex;
  final double confidence;
  final ui.Rect boundingBox;

  const SkillPilotDetection({
    required this.label,
    required this.classIndex,
    required this.confidence,
    required this.boundingBox,
  });

  double get confidencePercent => confidence * 100;
}

class _PreprocessedImage {
  final List<List<List<List<double>>>> input;
  final double scale;
  final double paddingX;
  final double paddingY;
  final int originalWidth;
  final int originalHeight;

  const _PreprocessedImage({
    required this.input,
    required this.scale,
    required this.paddingX,
    required this.paddingY,
    required this.originalWidth,
    required this.originalHeight,
  });
}

class _Candidate {
  final int classIndex;
  final double confidence;
  final double x1;
  final double y1;
  final double x2;
  final double y2;

  const _Candidate({
    required this.classIndex,
    required this.confidence,
    required this.x1,
    required this.y1,
    required this.x2,
    required this.y2,
  });
}

class SkillPilotObjectDetectionService {
  static const String _modelPath =
      'assets/models/skillpilot_objects/skillpilot_objects.tflite';

  static const String _labelsPath =
      'assets/models/skillpilot_objects/skillpilot_objects_labels.json';

  static const int imageSize = 640;
  static const int expectedClasses = 11;
  static const int expectedCandidates = 8400;

  static const double confidenceThreshold = 0.10;
  static const double iouThreshold = 0.45;
  static const int maxDetections = 100;

  Interpreter? _interpreter;
  List<String> _labels = [];

  bool _isDisposed = false;

  bool get isLoaded => _interpreter != null;

  List<String> get labels => List.unmodifiable(_labels);

  Future<void> loadModel() async {
    if (_isDisposed) {
      throw StateError(
        'SkillPilotObjectDetectionService has been disposed.',
      );
    }

    if (_interpreter != null) return;

    final interpreter = await Interpreter.fromAsset(_modelPath);

    try {
      final labelsJson = await rootBundle.loadString(_labelsPath);

      final labels = List<String>.from(
        jsonDecode(labelsJson) as List,
      );

      final inputShape =
          interpreter.getInputTensors().first.shape;

      final outputShape =
          interpreter.getOutputTensors().first.shape;

      debugPrint('YOLO INPUT SHAPE: $inputShape');
      debugPrint('YOLO OUTPUT SHAPE: $outputShape');

      if (inputShape.length != 4 ||
          inputShape[0] != 1 ||
          inputShape[1] != 3 ||
          inputShape[2] != imageSize ||
          inputShape[3] != imageSize) {
        throw Exception(
          'Unexpected YOLO input shape: $inputShape',
        );
      }

      if (outputShape.length != 3 ||
          outputShape[0] != 1 ||
          outputShape[1] != expectedClasses + 4 ||
          outputShape[2] != expectedCandidates) {
        throw Exception(
          'Unexpected YOLO output shape: $outputShape',
        );
      }

      if (labels.length != expectedClasses) {
        throw Exception(
          'Expected $expectedClasses labels, '
              'but found ${labels.length}.',
        );
      }

      _labels = labels;
      _interpreter = interpreter;

      debugPrint('YOLO MODEL LOADED SUCCESSFULLY');
      debugPrint('YOLO LABELS: $_labels');
    } catch (_) {
      interpreter.close();
      rethrow;
    }
  }

  Future<List<SkillPilotDetection>> detectObjects({
    required Uint8List imageBytes,
    double? customConfidenceThreshold,
    double? customIouThreshold,
  }) async {
    if (_isDisposed) {
      throw StateError(
        'SkillPilotObjectDetectionService has been disposed.',
      );
    }

    await loadModel();

    final interpreter = _interpreter!;

    final preprocessed = await _preprocessImage(imageBytes);

    final output = List.generate(
      1,
          (_) => List.generate(
        expectedClasses + 4,
            (_) => List<double>.filled(
          expectedCandidates,
          0.0,
        ),
      ),
    );

    interpreter.run(preprocessed.input, output);

    // YOLO OUTPUT DIAGNOSTICS

    double maxScore = 0;
    int maxClass = -1;
    int maxIndex = -1;

    int above05 = 0;
    int above10 = 0;
    int above25 = 0;

    for (int c = 0; c < expectedClasses; c++) {
      for (int i = 0; i < expectedCandidates; i++) {
        final score = output[0][4 + c][i];

        if (!score.isFinite) continue;

        if (score > maxScore) {
          maxScore = score;
          maxClass = c;
          maxIndex = i;
        }

        if (score >= 0.05) above05++;
        if (score >= 0.10) above10++;
        if (score >= 0.25) above25++;
      }
    }

    debugPrint('========== YOLO DIAGNOSTICS ==========');
    debugPrint('Maximum confidence: $maxScore');
    debugPrint('Best class index: $maxClass');

    debugPrint(
      'Best class label: '
          '${maxClass >= 0 && maxClass < _labels.length ? _labels[maxClass] : "None"}',
    );

    debugPrint('Best candidate index: $maxIndex');
    debugPrint('Scores >= 0.05: $above05');
    debugPrint('Scores >= 0.10: $above10');
    debugPrint('Scores >= 0.25: $above25');

    if (maxIndex >= 0) {
      debugPrint(
        'Best box: '
            'x=${output[0][0][maxIndex]}, '
            'y=${output[0][1][maxIndex]}, '
            'w=${output[0][2][maxIndex]}, '
            'h=${output[0][3][maxIndex]}',
      );
    }

    debugPrint('======================================');

    final candidates = _decodeOutput(
      output[0],
      preprocessed,
      customConfidenceThreshold ?? confidenceThreshold,
    );

    debugPrint(
      'YOLO CANDIDATES BEFORE NMS: ${candidates.length}',
    );

    final selected = _applyNms(
      candidates,
      customIouThreshold ?? iouThreshold,
    );

    debugPrint(
      'YOLO DETECTIONS AFTER NMS: ${selected.length}',
    );

    return selected.take(maxDetections).map((candidate) {
      return SkillPilotDetection(
        label: _labels[candidate.classIndex],
        classIndex: candidate.classIndex,
        confidence: candidate.confidence,
        boundingBox: ui.Rect.fromLTRB(
          candidate.x1,
          candidate.y1,
          candidate.x2,
          candidate.y2,
        ),
      );
    }).toList();
  }

  Future<_PreprocessedImage> _preprocessImage(
      Uint8List imageBytes,
      ) async {
    final codec = await ui.instantiateImageCodec(imageBytes);
    final frame = await codec.getNextFrame();
    final originalImage = frame.image;

    try {
      final originalWidth = originalImage.width;
      final originalHeight = originalImage.height;

      if (originalWidth <= 0 || originalHeight <= 0) {
        throw Exception('Invalid image dimensions.');
      }

      final scale = math.min(
        imageSize / originalWidth,
        imageSize / originalHeight,
      );

      final resizedWidth = originalWidth * scale;
      final resizedHeight = originalHeight * scale;

      final paddingX = (imageSize - resizedWidth) / 2;
      final paddingY = (imageSize - resizedHeight) / 2;

      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);

      canvas.drawColor(
        const ui.Color(0xFF727272),
        ui.BlendMode.src,
      );

      canvas.drawImageRect(
        originalImage,
        ui.Rect.fromLTWH(
          0,
          0,
          originalWidth.toDouble(),
          originalHeight.toDouble(),
        ),
        ui.Rect.fromLTWH(
          paddingX,
          paddingY,
          resizedWidth,
          resizedHeight,
        ),
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );

      final picture = recorder.endRecording();

      final resizedImage = await picture.toImage(
        imageSize,
        imageSize,
      );

      picture.dispose();

      try {
        final byteData = await resizedImage.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        );

        if (byteData == null) {
          throw Exception('Could not preprocess the image.');
        }

        final pixels = byteData.buffer.asUint8List(
          byteData.offsetInBytes,
          byteData.lengthInBytes,
        );

        final input = List.generate(
          1,
              (_) => List.generate(
            3,
                (channel) => List.generate(
              imageSize,
                  (y) => List.generate(
                imageSize,
                    (x) {
                  final pixelIndex =
                      (y * imageSize + x) * 4;

                  return pixels[pixelIndex + channel] / 255.0;
                },
              ),
            ),
          ),
        );

        return _PreprocessedImage(
          input: input,
          scale: scale,
          paddingX: paddingX,
          paddingY: paddingY,
          originalWidth: originalWidth,
          originalHeight: originalHeight,
        );
      } finally {
        resizedImage.dispose();
      }
    } finally {
      originalImage.dispose();
      codec.dispose();
    }
  }

  List<_Candidate> _decodeOutput(
      List<List<double>> output,
      _PreprocessedImage image,
      double threshold,
      ) {
    final candidates = <_Candidate>[];

    for (int i = 0; i < expectedCandidates; i++) {
      double bestScore = 0;
      int bestClass = -1;

      for (int classIndex = 0;
      classIndex < expectedClasses;
      classIndex++) {
        final score = output[4 + classIndex][i];

        if (score.isFinite && score > bestScore) {
          bestScore = score;
          bestClass = classIndex;
        }
      }

      if (bestClass < 0 || bestScore < threshold) {
        continue;
      }

      double centerX = output[0][i];
      double centerY = output[1][i];
      double width = output[2][i];
      double height = output[3][i];

      if (!centerX.isFinite ||
          !centerY.isFinite ||
          !width.isFinite ||
          !height.isFinite ||
          width <= 0 ||
          height <= 0) {
        continue;
      }

      // Convert normalized coordinates to model pixels.
      final isNormalized =
          centerX.abs() <= 2.0 &&
              centerY.abs() <= 2.0 &&
              width.abs() <= 2.0 &&
              height.abs() <= 2.0;

      if (isNormalized) {
        centerX *= imageSize;
        centerY *= imageSize;
        width *= imageSize;
        height *= imageSize;
      }

      final modelX1 = centerX - width / 2;
      final modelY1 = centerY - height / 2;
      final modelX2 = centerX + width / 2;
      final modelY2 = centerY + height / 2;

      final x1 = ((modelX1 - image.paddingX) / image.scale)
          .clamp(0.0, image.originalWidth.toDouble())
          .toDouble();

      final y1 = ((modelY1 - image.paddingY) / image.scale)
          .clamp(0.0, image.originalHeight.toDouble())
          .toDouble();

      final x2 = ((modelX2 - image.paddingX) / image.scale)
          .clamp(0.0, image.originalWidth.toDouble())
          .toDouble();

      final y2 = ((modelY2 - image.paddingY) / image.scale)
          .clamp(0.0, image.originalHeight.toDouble())
          .toDouble();

      if (x2 <= x1 || y2 <= y1) {
        continue;
      }

      candidates.add(
        _Candidate(
          classIndex: bestClass,
          confidence: bestScore.clamp(0.0, 1.0).toDouble(),
          x1: x1,
          y1: y1,
          x2: x2,
          y2: y2,
        ),
      );
    }

    debugPrint(
      'YOLO DECODE: ${candidates.length} valid candidates',
    );

    return candidates;
  }

  List<_Candidate> _applyNms(
      List<_Candidate> candidates,
      double threshold,
      ) {
    candidates.sort(
          (a, b) => b.confidence.compareTo(a.confidence),
    );

    final selected = <_Candidate>[];

    while (candidates.isNotEmpty) {
      final best = candidates.removeAt(0);
      selected.add(best);

      candidates.removeWhere((candidate) {
        if (candidate.classIndex != best.classIndex) {
          return false;
        }

        return _calculateIou(best, candidate) > threshold;
      });

      if (selected.length >= maxDetections) break;
    }

    return selected;
  }

  double _calculateIou(
      _Candidate a,
      _Candidate b,
      ) {
    final intersectionX1 = math.max(a.x1, b.x1);
    final intersectionY1 = math.max(a.y1, b.y1);
    final intersectionX2 = math.min(a.x2, b.x2);
    final intersectionY2 = math.min(a.y2, b.y2);

    final intersectionWidth =
    math.max(0.0, intersectionX2 - intersectionX1);

    final intersectionHeight =
    math.max(0.0, intersectionY2 - intersectionY1);

    final intersectionArea =
        intersectionWidth * intersectionHeight;

    final areaA = (a.x2 - a.x1) * (a.y2 - a.y1);
    final areaB = (b.x2 - b.x1) * (b.y2 - b.y1);

    final unionArea = areaA + areaB - intersectionArea;

    if (unionArea <= 0) return 0;

    return intersectionArea / unionArea;
  }

  void dispose() {
    if (_isDisposed) return;

    _interpreter?.close();
    _interpreter = null;
    _labels.clear();
    _isDisposed = true;
  }
}
