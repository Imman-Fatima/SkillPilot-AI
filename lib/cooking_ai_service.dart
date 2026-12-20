
import 'dart:convert';
import 'dart:ui' as ui;


import 'package:flutter/services.dart';
import 'package:flutter_litert/flutter_litert.dart';

class CookingPrediction {
  final String label;
  final double confidence;

  const CookingPrediction({
    required this.label,
    required this.confidence,
  });
}

class CookingAIService {
  static const int imageSize = 224;

  static const Map<String, Map<String, String>> _modelFiles = {
    'Vegetables': {
      'model': 'assets/models/cooking/vegetables.tflite',
      'labels': 'assets/models/cooking/vegetables_labels.json',
    },
    'Eggs': {
      'model': 'assets/models/cooking/eggs.tflite',
      'labels': 'assets/models/cooking/eggs_labels.json',
    },
    'Utensils': {
      'model': 'assets/models/cooking/utensils.tflite',
      'labels': 'assets/models/cooking/utensils_labels.json',
    },
  };

  final Map<String, Interpreter> _interpreters = {};
  final Map<String, List<String>> _labels = {};

  bool _isDisposed = false;

  List<String> get categories => _modelFiles.keys.toList();

  Future<void> loadModel(String category) async {
    if (_isDisposed) {
      throw StateError('CookingAIService has been disposed.');
    }

    if (!_modelFiles.containsKey(category)) {
      throw ArgumentError('Unknown cooking category: $category');
    }

    if (_interpreters.containsKey(category)) return;

    final files = _modelFiles[category]!;

    final interpreter = await Interpreter.fromAsset(
      files['model']!,
    );

    try {
      final labelsJson = await rootBundle.loadString(
        files['labels']!,
      );

      final labels = List<String>.from(
        jsonDecode(labelsJson) as List,
      );

      final inputShape =
          interpreter.getInputTensors().first.shape;

      final outputShape =
          interpreter.getOutputTensors().first.shape;

      if (inputShape.length != 4 ||
          inputShape[1] != imageSize ||
          inputShape[2] != imageSize ||
          inputShape[3] != 3) {
        throw Exception(
          'Unexpected input shape for $category: $inputShape',
        );
      }

      if (outputShape.last != labels.length) {
        throw Exception(
          'Labels count does not match model output for $category.',
        );
      }

      _interpreters[category] = interpreter;
      _labels[category] = labels;
    } catch (_) {
      interpreter.close();
      rethrow;
    }
  }

  Future<CookingPrediction> predict({
    required String category,
    required Uint8List imageBytes,
  }) async {
    if (_isDisposed) {
      throw StateError('CookingAIService has been disposed.');
    }

    await loadModel(category);

    final interpreter = _interpreters[category]!;
    final labels = _labels[category]!;

    final input = await _preprocessImage(imageBytes);

    final output = List.generate(
      1,
      (_) => List<double>.filled(labels.length, 0.0),
    );

    interpreter.run(input, output);

    final scores = output[0];

    int bestIndex = 0;

    for (int i = 1; i < scores.length; i++) {
      if (scores[i] > scores[bestIndex]) {
        bestIndex = i;
      }
    }

    final confidence = scores[bestIndex]
        .clamp(0.0, 1.0)
        .toDouble();

    return CookingPrediction(
      label: labels[bestIndex],
      confidence: confidence * 100,
    );
  }

  Future<List<List<List<List<double>>>>> _preprocessImage(
    Uint8List imageBytes,
  ) async {
    final codec = await ui.instantiateImageCodec(
      imageBytes,
      targetWidth: imageSize,
      targetHeight: imageSize,
    );

    final frame = await codec.getNextFrame();
    final image = frame.image;

    try {
      final byteData = await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );

      if (byteData == null) {
        throw Exception('Could not process selected image.');
      }

      final pixels = byteData.buffer.asUint8List(
        byteData.offsetInBytes,
        byteData.lengthInBytes,
      );

      final input = List.generate(
        1,
        (_) => List.generate(
          imageSize,
          (y) => List.generate(
            imageSize,
            (x) {
              final index = (y * imageSize + x) * 4;

              return <double>[
                pixels[index].toDouble(),
                pixels[index + 1].toDouble(),
                pixels[index + 2].toDouble(),
              ];
            },
          ),
        ),
      );

      return input;
    } finally {
      image.dispose();
      codec.dispose();
    }
  }

  void dispose() {
    if (_isDisposed) return;

    for (final interpreter in _interpreters.values) {
      interpreter.close();
    }

    _interpreters.clear();
    _labels.clear();
    _isDisposed = true;
  }
}
