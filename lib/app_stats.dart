import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_theme.dart';

// ---------------------------------------------------------------------
// Gold accent colours (used as small touches on top of the teal theme)
// ---------------------------------------------------------------------
const Color kGold = Color(0xFF60A5FA);
const Color kGoldDark = Color(0xFF2F6FEB);

const LinearGradient kGoldGradient = LinearGradient(
  colors: [kGoldDark, kGold],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

const String quizHistoryStoreKey = 'skillpilot_quiz_history_v1';
const String notesStoreKey = 'skillpilot_study_notes_v1';
const String profilePhotoKey = 'profile_photo_path';

/// Bumped whenever streak / goal / history data changes, so widgets refresh.
final ValueNotifier<int> statsTick = ValueNotifier<int>(0);

String _dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

// ---------------------------------------------------------------------
// Streak + daily goal
// ---------------------------------------------------------------------
class StatsData {
  final int streak;
  final int best;
  final int today;
  final int goal;
  final List<bool> lastSeven; // oldest -> today

  const StatsData({
    required this.streak,
    required this.best,
    required this.today,
    required this.goal,
    required this.lastSeven,
  });
}

Future<StatsData> loadStats() async {
  final prefs = await SharedPreferences.getInstance();
  final now = DateTime.now();
  final today = _dayKey(now);
  final yesterday = _dayKey(now.subtract(const Duration(days: 1)));
  final last = prefs.getString('streak_last');
  int streak = prefs.getInt('streak_count') ?? 0;
  if (last != today && last != yesterday) streak = 0;

  final days = prefs.getStringList('activity_days') ?? <String>[];
  final lastSeven = <bool>[];
  for (int i = 6; i >= 0; i--) {
    lastSeven.add(days.contains(_dayKey(now.subtract(Duration(days: i)))));
  }

  final todayCount =
  prefs.getString('goal_date') == today ? (prefs.getInt('goal_count') ?? 0) : 0;

  return StatsData(
    streak: streak,
    best: prefs.getInt('streak_best') ?? 0,
    today: todayCount,
    goal: prefs.getInt('goal_target') ?? 3,
    lastSeven: lastSeven,
  );
}

/// Call this when the learner does something useful (quiz, note, chat...).
Future<void> recordActivity() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final today = _dayKey(now);
    final yesterday = _dayKey(now.subtract(const Duration(days: 1)));
    final last = prefs.getString('streak_last');
    int streak = prefs.getInt('streak_count') ?? 0;

    if (last != today) {
      streak = (last == yesterday) ? streak + 1 : 1;
      await prefs.setInt('streak_count', streak);
      await prefs.setString('streak_last', today);
      final best = prefs.getInt('streak_best') ?? 0;
      if (streak > best) await prefs.setInt('streak_best', streak);
    }

    final days = prefs.getStringList('activity_days') ?? <String>[];
    if (!days.contains(today)) {
      days.add(today);
      while (days.length > 30) {
        days.removeAt(0);
      }
      await prefs.setStringList('activity_days', days);
    }

    final count =
    prefs.getString('goal_date') == today ? (prefs.getInt('goal_count') ?? 0) : 0;
    await prefs.setString('goal_date', today);
    await prefs.setInt('goal_count', count + 1);
    statsTick.value++;
  } catch (_) {}
}

Future<void> setDailyGoal(int goal) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setInt('goal_target', goal);
  statsTick.value++;
}

Future<void> resetStreak() async {
  final prefs = await SharedPreferences.getInstance();
  for (final k in [
    'streak_count',
    'streak_last',
    'streak_best',
    'activity_days',
    'goal_date',
    'goal_count',
  ]) {
    await prefs.remove(k);
  }
  statsTick.value++;
}

// ---------------------------------------------------------------------
// Favorites (saved skills)
// ---------------------------------------------------------------------
Future<Set<String>> loadFavorites() async {
  final prefs = await SharedPreferences.getInstance();
  return (prefs.getStringList('favorite_skills') ?? <String>[]).toSet();
}

Future<bool> toggleFavorite(String name) async {
  final prefs = await SharedPreferences.getInstance();
  final favs = (prefs.getStringList('favorite_skills') ?? <String>[]).toList();
  final nowFav = !favs.contains(name);
  if (nowFav) {
    favs.add(name);
  } else {
    favs.remove(name);
  }
  await prefs.setStringList('favorite_skills', favs);
  statsTick.value++;
  return nowFav;
}

class FavoriteButton extends StatefulWidget {
  const FavoriteButton({super.key, required this.name});
  final String name;

  @override
  State<FavoriteButton> createState() => _FavoriteButtonState();
}

class _FavoriteButtonState extends State<FavoriteButton> {
  bool fav = false;

  @override
  void initState() {
    super.initState();
    loadFavorites().then((set) {
      if (mounted) setState(() => fav = set.contains(widget.name));
    });
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: fav ? 'Remove from Saved' : 'Save',
      icon: Icon(
        fav ? Icons.star_rounded : Icons.star_border_rounded,
        color: fav ? kGold : cText,
        size: 26,
      ),
      onPressed: () async {
        final now = await toggleFavorite(widget.name);
        if (!mounted) return;
        setState(() => fav = now);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(now ? 'Added to Saved' : 'Removed from Saved'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------
// Quiz history
// ---------------------------------------------------------------------
Future<List<Map<String, dynamic>>> loadQuizHistory() async {
  final prefs = await SharedPreferences.getInstance();
  final raw = prefs.getStringList(quizHistoryStoreKey) ?? <String>[];
  final out = <Map<String, dynamic>>[];
  for (final item in raw) {
    try {
      out.add(Map<String, dynamic>.from(jsonDecode(item) as Map));
    } catch (_) {}
  }
  return out;
}

Future<void> addQuizResult(String category, int score, int total) async {
  final prefs = await SharedPreferences.getInstance();
  final list = prefs.getStringList(quizHistoryStoreKey) ?? <String>[];
  list.add(jsonEncode({
    'category': category,
    'score': score,
    'total': total,
    'percentage': total == 0 ? 0 : (score / total * 100).round(),
    'date': DateTime.now().toIso8601String(),
  }));
  await prefs.setStringList(quizHistoryStoreKey, list);
  statsTick.value++;
}

Future<void> clearQuizHistory() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove(quizHistoryStoreKey);
  statsTick.value++;
}

// ---------------------------------------------------------------------
// Notes helper (used by Cortex "Save as note")
// ---------------------------------------------------------------------
Future<void> saveNoteFromText({
  required String subject,
  required String title,
  required String content,
}) async {
  final prefs = await SharedPreferences.getInstance();
  final raw = prefs.getString(notesStoreKey);
  List<dynamic> notes = [];
  if (raw != null) {
    try {
      notes = jsonDecode(raw) as List<dynamic>;
    } catch (_) {}
  }
  notes.insert(0, {
    'subject': subject,
    'title': title,
    'content': content,
    'createdAt': DateTime.now().toIso8601String(),
    'pinned': false,
  });
  await prefs.setString(notesStoreKey, jsonEncode(notes));
  await recordActivity();
}

// ---------------------------------------------------------------------
// Streak card for the dashboard
// ---------------------------------------------------------------------
class StreakCard extends StatefulWidget {
  const StreakCard({super.key});

  @override
  State<StreakCard> createState() => _StreakCardState();
}

class _StreakCardState extends State<StreakCard> {
  StatsData? data;

  @override
  void initState() {
    super.initState();
    statsTick.addListener(refresh);
    refresh();
  }

  @override
  void dispose() {
    statsTick.removeListener(refresh);
    super.dispose();
  }

  Future<void> refresh() async {
    final d = await loadStats();
    if (mounted) setState(() => data = d);
  }

  Future<void> pickGoal() async {
    final current = data?.goal ?? 3;
    final chosen = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: cCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Daily goal',
                  style: TextStyle(
                      color: cText, fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text('Activities per day (quiz, note, Cortex chat)',
                  style: TextStyle(color: cMuted, fontSize: 12)),
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final g in [1, 2, 3, 5, 7, 10])
                    ChoiceChip(
                      label: Text('$g'),
                      selected: current == g,
                      selectedColor: kTeal,
                      labelStyle: TextStyle(
                        color: current == g ? Colors.white : cText,
                        fontWeight: FontWeight.w800,
                      ),
                      onSelected: (_) => Navigator.pop(sheetContext, g),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (chosen != null) await setDailyGoal(chosen);
  }

  @override
  Widget build(BuildContext context) {
    final d = data;
    if (d == null) return const SizedBox(height: 4);
    final progress = d.goal == 0 ? 0.0 : (d.today / d.goal).clamp(0.0, 1.0);
    final done = d.today >= d.goal;
    const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final now = DateTime.now();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: softCard(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  gradient: kGoldGradient,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(Icons.local_fire_department_rounded,
                    color: Colors.white, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${d.streak} day streak',
                        style: TextStyle(
                            color: cText,
                            fontSize: 18,
                            fontWeight: FontWeight.w900)),
                    Text('Best: ${d.best} days',
                        style: TextStyle(color: cMuted, fontSize: 12)),
                  ],
                ),
              ),
              TextButton(
                onPressed: pickGoal,
                child: const Text('Goal',
                    style: TextStyle(
                        color: kTeal, fontWeight: FontWeight.w800)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text(done ? 'Goal complete!' : 'Today',
                  style: TextStyle(
                      color: done ? kGoldDark : cMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w800)),
              const Spacer(),
              Text('${d.today} / ${d.goal}',
                  style: TextStyle(
                      color: cText, fontSize: 12, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 9,
              backgroundColor: cSoft,
              valueColor: AlwaysStoppedAnimation<Color>(done ? kGold : kTeal),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (int i = 0; i < 7; i++)
                Column(
                  children: [
                    Container(
                      height: 28,
                      width: 28,
                      decoration: BoxDecoration(
                        color: d.lastSeven[i] ? kGold : cSoft,
                        shape: BoxShape.circle,
                      ),
                      child: d.lastSeven[i]
                          ? const Icon(Icons.check_rounded,
                          size: 17, color: Colors.white)
                          : null,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      letters[now
                          .subtract(Duration(days: 6 - i))
                          .weekday -
                          1],
                      style: TextStyle(color: cMuted, fontSize: 10),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------
// Quiz history screen
// ---------------------------------------------------------------------
class QuizHistoryScreen extends StatefulWidget {
  const QuizHistoryScreen({super.key});

  @override
  State<QuizHistoryScreen> createState() => _QuizHistoryScreenState();
}

class _QuizHistoryScreenState extends State<QuizHistoryScreen> {
  List<Map<String, dynamic>> items = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final list = await loadQuizHistory();
    if (!mounted) return;
    setState(() {
      items = list.reversed.toList();
      loading = false;
    });
  }

  Future<void> clearAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear history?'),
        content: const Text('All quiz results will be deleted.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Clear')),
        ],
      ),
    );
    if (ok == true) {
      await clearQuizHistory();
      await load();
    }
  }

  String dateText(String? iso) {
    final d = DateTime.tryParse(iso ?? '');
    if (d == null) return '';
    const m = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${d.day} ${m[d.month - 1]}, ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  Widget summaryBox(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: softCard(16),
        child: Column(
          children: [
            Text(value,
                style: const TextStyle(
                    color: kTeal, fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(color: cMuted, fontSize: 11)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final percents =
    items.map((e) => (e['percentage'] as num?)?.toInt() ?? 0).toList();
    final avg = percents.isEmpty
        ? 0
        : (percents.reduce((a, b) => a + b) / percents.length).round();
    final best = percents.isEmpty ? 0 : percents.reduce((a, b) => a > b ? a : b);
    final recent = items.take(8).toList().reversed.toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quiz History'),
        actions: [
          if (items.isNotEmpty)
            IconButton(
              tooltip: 'Clear history',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: clearAll,
            ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : items.isEmpty
          ? Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.history_rounded, size: 64, color: cMuted),
            const SizedBox(height: 12),
            Text('No quizzes yet',
                style: TextStyle(
                    color: cText,
                    fontSize: 18,
                    fontWeight: FontWeight.w800)),
          ],
        ),
      )
          : ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              summaryBox('${items.length}', 'Attempts'),
              const SizedBox(width: 10),
              summaryBox('$avg%', 'Average'),
              const SizedBox(width: 10),
              summaryBox('$best%', 'Best'),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: softCard(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Recent scores',
                    style: TextStyle(
                        color: cText,
                        fontWeight: FontWeight.w800,
                        fontSize: 14)),
                const SizedBox(height: 14),
                SizedBox(
                  height: 110,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      for (final r in recent)
                        Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text('${r['percentage'] ?? 0}',
                                style: TextStyle(
                                    color: cMuted, fontSize: 10)),
                            const SizedBox(height: 3),
                            Container(
                              width: 22,
                              height: 8 +
                                  78 *
                                      (((r['percentage'] as num?) ??
                                          0)
                                          .toDouble() /
                                          100),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: ((r['percentage']
                                  as num?) ??
                                      0) >=
                                      60
                                      ? [kTeal, kMint]
                                      : [kGoldDark, kGold],
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                ),
                                borderRadius:
                                BorderRadius.circular(6),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          for (final r in items)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: softCard(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: ((r['percentage'] as num?) ?? 0) >= 60
                          ? kTeal.withAlpha(30)
                          : kGold.withAlpha(40),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text('${r['percentage'] ?? 0}%',
                        style: TextStyle(
                            color: ((r['percentage'] as num?) ?? 0) >=
                                60
                                ? kTeal
                                : kGoldDark,
                            fontWeight: FontWeight.w900)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${r['category'] ?? 'Quiz'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: cText,
                                fontWeight: FontWeight.w800,
                                fontSize: 14)),
                        Text(dateText(r['date'] as String?),
                            style: TextStyle(
                                color: cMuted, fontSize: 11)),
                      ],
                    ),
                  ),
                  Text('${r['score']}/${r['total']}',
                      style: TextStyle(
                          color: cText,
                          fontWeight: FontWeight.w800)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------
// Small stats row for the profile page
// ---------------------------------------------------------------------
class ProfileStatsRow extends StatefulWidget {
  const ProfileStatsRow({super.key, this.onNotes});

  /// Opens the notes screen (defined in main.dart).
  final VoidCallback? onNotes;

  @override
  State<ProfileStatsRow> createState() => _ProfileStatsRowState();
}

class _ProfileStatsRowState extends State<ProfileStatsRow> {
  int streak = 0;
  int quizzes = 0;
  int notes = 0;

  @override
  void initState() {
    super.initState();
    statsTick.addListener(refresh);
    refresh();
  }

  @override
  void dispose() {
    statsTick.removeListener(refresh);
    super.dispose();
  }

  Future<void> refresh() async {
    final stats = await loadStats();
    final history = await loadQuizHistory();
    final prefs = await SharedPreferences.getInstance();
    int noteCount = 0;
    final raw = prefs.getString(notesStoreKey);
    if (raw != null) {
      try {
        noteCount = (jsonDecode(raw) as List<dynamic>).length;
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      streak = stats.streak;
      quizzes = history.length;
      notes = noteCount;
    });
  }

  Widget box(IconData icon, Color color, String value, String label,
      VoidCallback? onTap) {
    return Expanded(
      child: Container(
        decoration: softCard(16),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Column(
                children: [
                  Icon(icon, color: color, size: 22),
                  const SizedBox(height: 6),
                  Text(value,
                      style: TextStyle(
                          color: cText,
                          fontSize: 18,
                          fontWeight: FontWeight.w900)),
                  Text(label, style: TextStyle(color: cMuted, fontSize: 11)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void open(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        box(Icons.local_fire_department_rounded, kGold, '$streak', 'Streak',
                () => open(const StreakScreen())),
        const SizedBox(width: 10),
        box(Icons.quiz_rounded, kTeal, '$quizzes', 'Quizzes',
                () => open(const QuizHistoryScreen())),
        const SizedBox(width: 10),
        box(Icons.note_alt_rounded, kGoldDark, '$notes', 'Notes',
            widget.onNotes),
      ],
    );
  }
}

// ---------------------------------------------------------------------
// Streak details screen (opened from the profile)
// ---------------------------------------------------------------------
class StreakScreen extends StatelessWidget {
  const StreakScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Streak')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: const [
          StreakCard(),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------
// Profile info (name, phone, gender, photo)
// ---------------------------------------------------------------------
final ValueNotifier<int> profileTick = ValueNotifier<int>(0);

class ProfileInfo {
  final String first;
  final String last;
  final String phone;
  final String gender;
  final String? photo;

  const ProfileInfo({
    this.first = '',
    this.last = '',
    this.phone = '',
    this.gender = '',
    this.photo,
  });

  String get fullName => '$first $last'.trim();
}

Future<ProfileInfo> loadProfileInfo() async {
  final prefs = await SharedPreferences.getInstance();
  String? photo = prefs.getString(profilePhotoKey);
  if (photo != null && !File(photo).existsSync()) photo = null;
  return ProfileInfo(
    first: prefs.getString('profile_first') ?? '',
    last: prefs.getString('profile_last') ?? '',
    phone: prefs.getString('profile_phone') ?? '',
    gender: prefs.getString('profile_gender') ?? '',
    photo: photo,
  );
}

Future<void> saveProfileInfo({
  required String first,
  required String last,
  required String phone,
  required String gender,
}) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString('profile_first', first);
  await prefs.setString('profile_last', last);
  await prefs.setString('profile_phone', phone);
  await prefs.setString('profile_gender', gender);
  profileTick.value++;
}

Future<String?> pickAndSaveProfilePhoto() async {
  try {
    final result = await FilePicker.pickFiles(type: FileType.image);
    if (result.isEmpty) return null;
    final picked = result.first;
    if (picked.path == null) return null;
    final dir = await getApplicationDocumentsDirectory();
    final saved = await File(picked.path!).copy(
        '${dir.path}/profile_photo_${DateTime.now().millisecondsSinceEpoch}.jpg');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(profilePhotoKey, saved.path);
    profileTick.value++;
    return saved.path;
  } catch (_) {
    return null;
  }
}

Future<void> removeProfilePhoto() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove(profilePhotoKey);
  profileTick.value++;
}
