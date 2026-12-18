import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'art_screens.dart';
import 'cooking_screens.dart';
import 'garden_screens.dart';
import 'lab_screens.dart';
import 'skill_data.dart';
import 'skill_screens.dart';
import 'tools_common.dart';

/// Tools shown inside each skill page (Cooking, Gardening, Laboratory, Art).
List<Widget> buildSkillTools(BuildContext context, String category) {
  void go(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  Widget tile(IconData icon, String title, Widget screen) =>
      ActionTile(icon: icon, title: title, onTap: () => go(screen));

  final common = <Widget>[
    tile(Icons.school_rounded, 'Lessons', LessonsScreen(category: category)),
    tile(Icons.health_and_safety_rounded, 'Safety Checklist',
        ChecklistScreen(category: category)),
    tile(Icons.timer_rounded, 'Timer', TimerScreen(category: category)),
  ];

  if (category == 'Cooking') {
    return [
      ...common,
      tile(Icons.menu_book_rounded, 'Recipes', const RecipesScreen()),
      tile(Icons.shopping_cart_rounded, 'Shopping List',
          const ShoppingListScreen()),
      tile(Icons.auto_awesome_rounded, 'AI Kitchen Helper',
          const AiKitchenScreen()),
    ];
  }
  if (category == 'Gardening') {
    return [
      ...common,
      tile(Icons.local_florist_rounded, 'My Garden', const MyGardenScreen()),
      tile(Icons.eco_rounded, 'Plant Guide', const PlantGuideScreen()),
      tile(
        Icons.healing_rounded,
        'Plant Doctor (AI)',
        const AiPhotoScreen(
          title: 'Plant Doctor',
          icon: Icons.healing_rounded,
          buttonLabel: 'Diagnose my plant',
          noteSubject: 'Gardening',
          prompt: 'You are Cortex, a friendly plant doctor. Look at this plant '
              'photo. In plain text without markdown symbols, say: which plant '
              'it may be, any problem you can see (pests, disease, too much or '
              'too little water, sunlight or nutrients), and simple steps to '
              'fix it. If the photo is unclear or not a plant, say so.',
        ),
      ),
      tile(Icons.calendar_month_rounded, 'Season Calendar',
          const SeasonCalendarScreen()),
    ];
  }
  if (category == 'Laboratory') {
    return [
      ...common,
      tile(Icons.science_rounded, 'Experiments', const ExperimentsScreen()),
      tile(Icons.calculate_rounded, 'Lab Calculators',
          const LabCalculatorScreen()),
      tile(Icons.warning_amber_rounded, 'Lab Symbols Quiz',
          const LabQuizScreen(title: 'Lab Symbols', items: labSymbolQuiz)),
      tile(Icons.record_voice_over_rounded, 'Viva Questions',
          const LabQuizScreen(title: 'Viva Questions', items: labVivaQuiz)),
      tile(
        Icons.biotech_rounded,
        'Identify Apparatus (AI)',
        const AiPhotoScreen(
          title: 'Identify Apparatus',
          icon: Icons.biotech_rounded,
          buttonLabel: 'Identify',
          noteSubject: 'Laboratory',
          prompt: 'You are Cortex, a lab tutor. Look at this photo of laboratory '
              'equipment. In plain text without markdown symbols, name each '
              'apparatus you can see, say what it is used for, and give one '
              'safety tip for each. If unsure, say so.',
        ),
      ),
    ];
  }
  if (category == 'Art & Craft') {
    return [
      ...common,
      tile(Icons.brush_rounded, 'My Projects', const ArtProjectsScreen()),
      tile(Icons.color_lens_rounded, 'Colour Mixer',
          const ColourMixerScreen()),
      tile(Icons.palette_rounded, 'Colour Palettes', const PalettesScreen()),
      tile(Icons.flag_rounded, 'Daily Challenge',
          const DailyChallengeScreen()),
      tile(
        Icons.rate_review_rounded,
        'AI Art Feedback',
        const AiPhotoScreen(
          title: 'AI Art Feedback',
          icon: Icons.rate_review_rounded,
          buttonLabel: 'Get feedback',
          noteSubject: 'Art & Craft',
          prompt: 'You are Cortex, a kind art teacher. Look at this artwork or '
              'craft. In plain text without markdown symbols, say what you see, '
              'two things done well, two things to improve (composition, '
              'colours, shading, neatness) and one small exercise to practise.',
        ),
      ),
    ];
  }
  return [];
}
