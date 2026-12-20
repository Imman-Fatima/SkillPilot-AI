
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'training_history_service.dart';

class TrainingHistoryService {
  static const String _storageKey = 'skillpilot_training_history';

  // Save a completed training session.
  static Future<void> saveTraining({
    required String category,
    required String lessonTitle,
    required int totalSteps,
    required int completedSteps,
    required int skippedSteps,
    required int mistakes,
    required int score,
  }) async {
    final preferences = await SharedPreferences.getInstance();

    final history = await getHistory();

    final record = {
      'id': DateTime.now().microsecondsSinceEpoch.toString(),
      'category': category,
      'lessonTitle': lessonTitle,
      'totalSteps': totalSteps,
      'completedSteps': completedSteps,
      'skippedSteps': skippedSteps,
      'mistakes': mistakes,
      'score': score,
      'completedAt': DateTime.now().toIso8601String(),
    };

    history.insert(0, record);

    await preferences.setString(
      _storageKey,
      jsonEncode(history),
    );
  }

  // Retrieve all saved training sessions.
  static Future<List<Map<String, dynamic>>> getHistory() async {
    final preferences = await SharedPreferences.getInstance();

    final savedData = preferences.getString(_storageKey);

    if (savedData == null || savedData.isEmpty) {
      return [];
    }

    try {
      final decoded = jsonDecode(savedData) as List;

      return decoded
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
    } catch (_) {
      return [];
    }
  }

  // Calculate total completed training sessions.
  static Future<int> getTotalTrainings() async {
    final history = await getHistory();
    return history.length;
  }

  // Calculate average training score.
  static Future<double> getAverageScore() async {
    final history = await getHistory();

    if (history.isEmpty) return 0;

    final total = history.fold<int>(
      0,
          (sum, item) => sum + (item['score'] as int? ?? 0),
    );

    return total / history.length;
  }
}
