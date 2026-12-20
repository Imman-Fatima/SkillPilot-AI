
import 'skill_data.dart';

enum StepStatus {
  pending,
  completed,
  incorrect,
  skipped,
}

class LiveTrainingEngine {
  final String categoryName;
  final String? lessonId;

  late final Lesson lesson;

  int currentStepIndex = 0;
  int mistakeCount = 0;

  late List<StepStatus> stepStatuses;

  LiveTrainingEngine({
    required this.categoryName,
    this.lessonId,
  }) {
    final lessons = lessonsByCategory[categoryName] ?? [];

    if (lessons.isEmpty) {
      throw ArgumentError(
        'No lessons found for category: $categoryName',
      );
    }

    lesson = lessonId == null
        ? lessons.first
        : lessons.firstWhere(
          (item) => item.id == lessonId,
      orElse: () => lessons.first,
    );

    stepStatuses = List.filled(
      lesson.steps.length,
      StepStatus.pending,
    );
  }

  int get totalSteps => lesson.steps.length;

  int get completedSteps => stepStatuses
      .where((status) => status == StepStatus.completed)
      .length;

  int get skippedSteps => stepStatuses
      .where((status) => status == StepStatus.skipped)
      .length;

  String? get currentStep {
    if (isFinished) return null;
    return lesson.steps[currentStepIndex];
  }

  String? get nextStep {
    final nextIndex = currentStepIndex + 1;

    if (nextIndex >= totalSteps) return null;

    return lesson.steps[nextIndex];
  }

  bool get isFinished => currentStepIndex >= totalSteps;

  int get progressPercent {
    if (totalSteps == 0) return 0;
    return ((completedSteps / totalSteps) * 100).round();
  }

  bool get isSuccessful => isFinished && skippedSteps == 0;

  /// Call when the AI model verifies the current practical action.
  void verifyAction({
    required bool actionVerified,
  }) {
    if (isFinished) return;

    if (actionVerified) {
      stepStatuses[currentStepIndex] = StepStatus.completed;
      currentStepIndex++;
    } else {
      stepStatuses[currentStepIndex] = StepStatus.incorrect;
      mistakeCount++;
    }
  }

  /// Call when the learner intentionally skips a step.
  void skipCurrentStep() {
    if (isFinished) return;

    stepStatuses[currentStepIndex] = StepStatus.skipped;
    currentStepIndex++;
  }

  /// Reset the practical session.
  void reset() {
    currentStepIndex = 0;
    mistakeCount = 0;

    stepStatuses = List.filled(
      totalSteps,
      StepStatus.pending,
    );
  }
}
