import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_stats.dart';
import 'app_theme.dart';
import 'skill_data.dart';
import 'tools_common.dart';

// ---------------------------------------------------------------------
// LESSONS
// ---------------------------------------------------------------------
class LessonsScreen extends StatefulWidget {
  const LessonsScreen({super.key, required this.category});
  final String category;

  @override
  State<LessonsScreen> createState() => _LessonsScreenState();
}

class _LessonsScreenState extends State<LessonsScreen> {
  Map<String, int> done = {};
  List<String> completed = [];

  List<Lesson> get lessons => lessonsByCategory[widget.category] ?? [];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final map = <String, int>{};
    for (final l in lessons) {
      map[l.id] = (prefs.getStringList('lesson_steps_${l.id}') ?? []).length;
    }
    final comp = await loadCompletedLessons();
    if (!mounted) return;
    setState(() {
      done = map;
      completed = comp;
    });
  }

  @override
  Widget build(BuildContext context) {
    final levels = ['Beginner', 'Intermediate', 'Advanced'];
    return Scaffold(
      appBar: AppBar(title: Text('${widget.category} Lessons')),
      body: lessons.isEmpty
          ? emptyState(Icons.menu_book_rounded, 'No lessons yet')
          : ListView(
        padding: const EdgeInsets.all(20),
        children: [
          for (final level in levels)
            if (lessons.any((l) => l.level == level)) ...[
              sectionLabel(level),
              for (final l in lessons.where((l) => l.level == level))
                lessonCard(l),
            ],
        ],
      ),
    );
  }

  Widget lessonCard(Lesson l) {
    final count = done[l.id] ?? 0;
    final total = l.steps.length;
    final isDone = completed.contains(l.title);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: softCard(18),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    LessonDetailScreen(category: widget.category, lesson: l),
              ),
            );
            load();
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(l.title,
                          style: TextStyle(
                              color: cText,
                              fontWeight: FontWeight.w800,
                              fontSize: 15.5)),
                    ),
                    if (isDone)
                      const Icon(Icons.check_circle_rounded,
                          color: kTeal, size: 22),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    infoChip('${l.minutes} min', icon: Icons.schedule_rounded),
                    const SizedBox(width: 8),
                    infoChip('$total steps', icon: Icons.list_alt_rounded),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: total == 0 ? 0 : count / total,
                    minHeight: 7,
                    backgroundColor: cSoft,
                    valueColor: const AlwaysStoppedAnimation<Color>(kTeal),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class LessonDetailScreen extends StatefulWidget {
  const LessonDetailScreen(
      {super.key, required this.category, required this.lesson});
  final String category;
  final Lesson lesson;

  @override
  State<LessonDetailScreen> createState() => _LessonDetailScreenState();
}

class _LessonDetailScreenState extends State<LessonDetailScreen> {
  Set<int> ticked = {};
  bool loaded = false;

  String get key => 'lesson_steps_${widget.lesson.id}';

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(key) ?? [];
    if (!mounted) return;
    setState(() {
      ticked = saved.map(int.parse).toSet();
      loaded = true;
    });
  }

  Future<void> toggle(int i, bool value) async {
    setState(() {
      if (value) {
        ticked.add(i);
      } else {
        ticked.remove(i);
      }
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(key, ticked.map((e) => '$e').toList());
    if (ticked.length == widget.lesson.steps.length) {
      await markLessonCompleted(widget.lesson.title);
      if (mounted) showSnack(context, 'Lesson completed. Well done!');
    }
  }

  Future<void> reset() async {
    setState(() => ticked.clear());
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
    statsTick.value++;
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.lesson;
    final total = l.steps.length;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.title),
        actions: [
          IconButton(
            tooltip: 'Open timer',
            icon: const Icon(Icons.timer_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => TimerScreen(category: widget.category),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Reset progress',
            icon: const Icon(Icons.restart_alt_rounded),
            onPressed: reset,
          ),
        ],
      ),
      body: !loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: kGradient,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${ticked.length} of $total steps done',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: total == 0 ? 0 : ticked.length / total,
                    minHeight: 8,
                    backgroundColor: Colors.white24,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                        Colors.white),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          for (int i = 0; i < total; i++)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: softCard(16),
              child: CheckboxListTile(
                value: ticked.contains(i),
                onChanged: (v) => toggle(i, v ?? false),
                activeColor: kTeal,
                controlAffinity: ListTileControlAffinity.leading,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                title: Text(
                  'Step ${i + 1}',
                  style: TextStyle(
                      color: cMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w800),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(
                    l.steps[i],
                    style: TextStyle(
                      color: cText,
                      fontSize: 14.5,
                      height: 1.4,
                      decoration: ticked.contains(i)
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------
// SAFETY CHECKLIST
// ---------------------------------------------------------------------
class ChecklistScreen extends StatefulWidget {
  const ChecklistScreen({super.key, required this.category});
  final String category;

  @override
  State<ChecklistScreen> createState() => _ChecklistScreenState();
}

class _ChecklistScreenState extends State<ChecklistScreen> {
  final Set<int> ticked = {};

  List<String> get items => checklistByCategory[widget.category] ?? [];

  @override
  Widget build(BuildContext context) {
    final ready = items.isNotEmpty && ticked.length == items.length;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Safety Checklist'),
        actions: [
          IconButton(
            tooltip: 'Clear',
            icon: const Icon(Icons.restart_alt_rounded),
            onPressed: () => setState(ticked.clear),
          ),
        ],
      ),
      body: items.isEmpty
          ? emptyState(Icons.health_and_safety_rounded, 'No checklist yet')
          : Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                for (int i = 0; i < items.length; i++)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: softCard(16),
                    child: CheckboxListTile(
                      value: ticked.contains(i),
                      activeColor: kTeal,
                      controlAffinity: ListTileControlAffinity.leading,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                      onChanged: (v) => setState(() {
                        if (v == true) {
                          ticked.add(i);
                        } else {
                          ticked.remove(i);
                        }
                      }),
                      title: Text(items[i],
                          style: TextStyle(color: cText, fontSize: 14.5)),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
            child: GradientButton(
              label: ready
                  ? 'All set. Start!'
                  : '${ticked.length} / ${items.length} checked',
              icon: ready ? Icons.check_rounded : null,
              onPressed: ready
                  ? () {
                recordActivity();
                Navigator.pop(context);
              }
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------
// TIMER
// ---------------------------------------------------------------------
class TimerScreen extends StatefulWidget {
  const TimerScreen({
    super.key,
    this.category = 'Cooking',
    this.initialMinutes,
  });

  final String category;
  final int? initialMinutes;

  @override
  State<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends State<TimerScreen> {
  Timer? ticker;
  int totalSeconds = 300;
  int remaining = 300;
  bool running = false;
  late String category;

  List<int> get presets =>
      timerPresets[category] ?? const [1, 5, 10, 15, 30, 45];

  @override
  void initState() {
    super.initState();
    category = timerPresets.containsKey(widget.category)
        ? widget.category
        : 'Cooking';
    final m = widget.initialMinutes ?? presets[2 % presets.length];
    totalSeconds = m * 60;
    remaining = totalSeconds;
  }

  @override
  void dispose() {
    ticker?.cancel();
    super.dispose();
  }

  void setMinutes(int m) {
    ticker?.cancel();
    setState(() {
      running = false;
      totalSeconds = m * 60;
      remaining = totalSeconds;
    });
  }

  void toggle() {
    if (running) {
      ticker?.cancel();
      setState(() => running = false);
      return;
    }
    if (remaining <= 0) remaining = totalSeconds;
    setState(() => running = true);
    ticker = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (remaining <= 1) {
        t.cancel();
        setState(() {
          remaining = 0;
          running = false;
        });
        finished();
      } else {
        setState(() => remaining--);
      }
    });
  }

  void reset() {
    ticker?.cancel();
    setState(() {
      running = false;
      remaining = totalSeconds;
    });
  }

  void adjust(int deltaMinutes) {
    final next = (totalSeconds ~/ 60) + deltaMinutes;
    if (next < 1 || next > 180) return;
    setMinutes(next);
  }

  void finished() {
    HapticFeedback.heavyImpact();
    SystemSound.play(SystemSoundType.alert);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Time is up!'),
        content: const Text('Your timer has finished.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  String format(int s) {
    final m = (s ~/ 60).toString().padLeft(2, '0');
    final sec = (s % 60).toString().padLeft(2, '0');
    return '$m:$sec';
  }

  @override
  Widget build(BuildContext context) {
    final progress = totalSeconds == 0 ? 0.0 : remaining / totalSeconds;
    return Scaffold(
      appBar: AppBar(title: const Text('Timer')),
      body: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          Center(
            child: Container(
              height: 250,
              width: 250,
              decoration: BoxDecoration(
                color: cCard,
                shape: BoxShape.circle,
                boxShadow: softCard().boxShadow,
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    height: 210,
                    width: 210,
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 10,
                      backgroundColor: cSoft,
                      valueColor: const AlwaysStoppedAnimation<Color>(kTeal),
                    ),
                  ),
                  Text(
                    format(remaining),
                    style: TextStyle(
                      color: cText,
                      fontSize: 48,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.filledTonal(
                onPressed: running ? null : () => adjust(-1),
                icon: const Icon(Icons.remove_rounded),
              ),
              const SizedBox(width: 14),
              Text('${totalSeconds ~/ 60} min',
                  style: TextStyle(
                      color: cText, fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(width: 14),
              IconButton.filledTonal(
                onPressed: running ? null : () => adjust(1),
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in presets)
                ChoiceChip(
                  label: Text('$m min'),
                  selected: totalSeconds == m * 60,
                  selectedColor: kTeal,
                  labelStyle: TextStyle(
                    color: totalSeconds == m * 60 ? Colors.white : cText,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) => setMinutes(m),
                ),
            ],
          ),
          const SizedBox(height: 28),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: reset,
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 54)),
                  icon: const Icon(Icons.restart_alt_rounded),
                  label: const Text('Reset'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: GradientButton(
                  label: running ? 'Pause' : 'Start',
                  icon: running
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  onPressed: toggle,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------
// BADGES
// ---------------------------------------------------------------------
class _Badge {
  final IconData icon;
  final String title;
  final String subtitle;
  final int value;
  final int target;
  const _Badge(this.icon, this.title, this.subtitle, this.value, this.target);
  bool get unlocked => value >= target;
}

class BadgesScreen extends StatefulWidget {
  const BadgesScreen({super.key});

  @override
  State<BadgesScreen> createState() => _BadgesScreenState();
}

class _BadgesScreenState extends State<BadgesScreen> {
  List<_Badge>? badges;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final stats = await loadStats();
    final history = await loadQuizHistory();
    final prefs = await SharedPreferences.getInstance();
    final lessons = (prefs.getStringList(completedLessonsKey) ?? []).length;
    final cooked = prefs.getInt('cooked_count') ?? 0;
    final garden = (await loadJsonList('my_garden')).length;
    final projects = (await loadJsonList('art_projects'))
        .where((p) => p['status'] == 'Done')
        .length;
    final challenges = (prefs.getStringList('challenge_done') ?? []).length;
    int best = 0;
    for (final h in history) {
      final p = (h['percentage'] as num?)?.toInt() ?? 0;
      best = math.max(best, p);
    }
    final notesRaw = await loadJsonList(notesStoreKey);

    if (!mounted) return;
    setState(() {
      badges = [
        _Badge(Icons.school_rounded, 'First Lesson',
            'Complete 1 lesson', lessons, 1),
        _Badge(Icons.menu_book_rounded, 'Fast Learner',
            'Complete 5 lessons', lessons, 5),
        _Badge(Icons.quiz_rounded, 'Quiz Starter', 'Finish 1 quiz',
            history.length, 1),
        _Badge(Icons.workspace_premium_rounded, 'Quiz Master',
            'Finish 10 quizzes', history.length, 10),
        _Badge(Icons.emoji_events_rounded, 'Top Score',
            'Score 80% or more', best, 80),
        _Badge(Icons.local_fire_department_rounded, '3 Day Streak',
            'Learn 3 days in a row', stats.best, 3),
        _Badge(Icons.whatshot_rounded, '7 Day Streak',
            'Learn 7 days in a row', stats.best, 7),
        _Badge(Icons.note_alt_rounded, 'Note Taker', 'Save 3 notes',
            notesRaw.length, 3),
        _Badge(Icons.restaurant_rounded, 'Home Chef',
            'Finish 3 recipes in cooking mode', cooked, 3),
        _Badge(Icons.eco_rounded, 'Green Thumb', 'Add 3 plants to My Garden',
            garden, 3),
        _Badge(Icons.palette_rounded, 'Artist', 'Finish 2 art projects',
            projects, 2),
        _Badge(Icons.flag_rounded, 'Challenger', 'Do 5 daily challenges',
            challenges, 5),
      ];
    });
  }

  @override
  Widget build(BuildContext context) {
    final list = badges;
    final unlocked = list?.where((b) => b.unlocked).length ?? 0;
    return Scaffold(
      appBar: AppBar(title: const Text('Badges')),
      body: list == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: kGradient,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                const Icon(Icons.military_tech_rounded,
                    color: Colors.white, size: 40),
                const SizedBox(width: 14),
                Text('$unlocked of ${list.length} unlocked',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          const SizedBox(height: 18),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 14,
            crossAxisSpacing: 14,
            childAspectRatio: .92,
            children: [for (final b in list) badgeTile(b)],
          ),
        ],
      ),
    );
  }

  Widget badgeTile(_Badge b) {
    final progress = (b.value / b.target).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: softCard(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            height: 54,
            width: 54,
            decoration: BoxDecoration(
              gradient: b.unlocked ? kGradient : null,
              color: b.unlocked ? null : cSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(b.icon,
                color: b.unlocked ? Colors.white : cMuted, size: 28),
          ),
          const SizedBox(height: 10),
          Text(b.title,
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: b.unlocked ? cText : cMuted,
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5)),
          const SizedBox(height: 3),
          Text(b.subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(color: cMuted, fontSize: 10.5)),
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: cSoft,
              valueColor: const AlwaysStoppedAnimation<Color>(kTeal),
            ),
          ),
        ],
      ),
    );
  }
}
