import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_stats.dart';
import 'app_theme.dart';
import 'skill_data.dart';
import 'tools_common.dart';

// ---------------------------------------------------------------------
// COLOUR MIXER
// ---------------------------------------------------------------------
class ColourMixerScreen extends StatefulWidget {
  const ColourMixerScreen({super.key});

  @override
  State<ColourMixerScreen> createState() => _ColourMixerScreenState();
}

class _ColourMixerScreenState extends State<ColourMixerScreen> {
  String? first;
  String? second;

  List<dynamic>? get mix {
    if (first == null || second == null) return null;
    if (first == second) return [first!, artColours[first!]!];
    final pair = [first!, second!]..sort();
    return colourMixes[pair.join('+')];
  }

  Widget picker(String title, String? selected, ValueChanged<String> onPick) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: softCard(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: TextStyle(
                  color: cText, fontWeight: FontWeight.w800, fontSize: 14)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final entry in artColours.entries)
                GestureDetector(
                  onTap: () => onPick(entry.key),
                  child: Container(
                    height: 42,
                    width: 42,
                    decoration: BoxDecoration(
                      color: Color(entry.value),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected == entry.key ? kTeal : cBorder,
                        width: selected == entry.key ? 3.5 : 1,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (selected != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(selected,
                  style: TextStyle(color: cMuted, fontWeight: FontWeight.w700)),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final m = mix;
    return Scaffold(
      appBar: AppBar(title: const Text('Colour Mixer')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          picker('First colour', first, (v) => setState(() => first = v)),
          const SizedBox(height: 14),
          picker('Second colour', second, (v) => setState(() => second = v)),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: softCard(22),
            child: Column(
              children: [
                Text('Result',
                    style: TextStyle(
                        color: cMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2)),
                const SizedBox(height: 14),
                if (first == null || second == null)
                  Text('Choose two colours',
                      style: TextStyle(color: cMuted))
                else if (m == null)
                  Text('No simple mix. Try different colours.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: cMuted))
                else ...[
                    Container(
                      height: 84,
                      width: 84,
                      decoration: BoxDecoration(
                        color: Color(m[1] as int),
                        shape: BoxShape.circle,
                        border: Border.all(color: cBorder),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text('${m[0]}',
                        style: TextStyle(
                            color: cText,
                            fontSize: 20,
                            fontWeight: FontWeight.w900)),
                  ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------
// PALETTES
// ---------------------------------------------------------------------
class PalettesScreen extends StatelessWidget {
  const PalettesScreen({super.key});

  String hex(int c) =>
      '#${(c & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Colour Palettes')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Tap a colour to copy its code.',
              style: TextStyle(color: cMuted, fontSize: 12.5)),
          const SizedBox(height: 14),
          for (final p in palettes)
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(14),
              decoration: softCard(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.name,
                      style: TextStyle(
                          color: cText, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Row(
                      children: [
                        for (final c in p.colours)
                          Expanded(
                            child: GestureDetector(
                              onTap: () {
                                Clipboard.setData(ClipboardData(text: hex(c)));
                                showSnack(context, '${hex(c)} copied');
                              },
                              child: Container(
                                height: 64,
                                color: Color(c),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------
// ART PROJECTS
// ---------------------------------------------------------------------
class ArtProjectsScreen extends StatefulWidget {
  const ArtProjectsScreen({super.key});

  @override
  State<ArtProjectsScreen> createState() => _ArtProjectsScreenState();
}

class _ArtProjectsScreenState extends State<ArtProjectsScreen> {
  List<Map<String, dynamic>> projects = [];
  bool loading = true;

  static const statuses = ['Idea', 'In progress', 'Done'];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final list = await loadJsonList('art_projects');
    if (!mounted) return;
    setState(() {
      projects = list;
      loading = false;
    });
  }

  Future<void> cycle(int i) async {
    final current = statuses.indexOf('${projects[i]['status']}');
    final next = statuses[(current + 1) % statuses.length];
    setState(() => projects[i]['status'] = next);
    await saveJsonList('art_projects', projects);
    if (next == 'Done') {
      await recordActivity();
      if (mounted) showSnack(context, 'Project finished. Great work!');
    }
  }

  Future<void> remove(int i) async {
    setState(() => projects.removeAt(i));
    await saveJsonList('art_projects', projects);
  }

  Future<void> addProject() async {
    final controller = TextEditingController();
    String? photo;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: cCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
              22, 22, 22, MediaQuery.of(sheetContext).viewInsets.bottom + 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('New project',
                  style: TextStyle(
                      color: cText, fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                style: TextStyle(color: cText),
                decoration: toolInput('Project name',
                    hint: 'e.g. Sunset painting'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  final path = await pickImagePath();
                  if (path != null) setSheet(() => photo = path);
                },
                icon: const Icon(Icons.photo_camera_outlined),
                label: Text(photo == null ? 'Add photo' : 'Photo added'),
              ),
              const SizedBox(height: 16),
              GradientButton(
                label: 'Create',
                icon: Icons.check_rounded,
                onPressed: () {
                  if (controller.text.trim().isEmpty) return;
                  Navigator.pop(sheetContext, true);
                },
              ),
            ],
          ),
        ),
      ),
    );
    final name = controller.text.trim();
    if (ok == true && name.isNotEmpty) {
      projects.insert(0, {
        'title': name,
        'status': 'Idea',
        'created': DateTime.now().toIso8601String(),
        'photo': photo,
      });
      await saveJsonList('art_projects', projects);
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Projects')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: addProject,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New project'),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : projects.isEmpty
          ? emptyState(Icons.brush_rounded,
          'No projects yet.\nTap "New project" to start.')
          : ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
        children: [
          for (int i = 0; i < projects.length; i++) card(i),
        ],
      ),
    );
  }

  Widget card(int i) {
    final p = projects[i];
    final status = '${p['status']}';
    final photo = p['photo'] as String?;
    final hasPhoto = photo != null && File(photo).existsSync();
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: softCard(20),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Container(
              height: 72,
              width: 72,
              color: cSoft,
              child: hasPhoto
                  ? Image.file(File(photo), fit: BoxFit.cover)
                  : const Icon(Icons.brush_rounded, color: kTeal, size: 30),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${p['title']}',
                    style: TextStyle(
                        color: cText,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () => cycle(i),
                  child: Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      gradient: status == 'Done' ? kGradient : null,
                      color: status == 'Done' ? null : cSoft,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '$status  (tap to change)',
                      style: TextStyle(
                        color: status == 'Done' ? Colors.white : cText,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Delete',
            onPressed: () => remove(i),
            icon: Icon(Icons.delete_outline_rounded, color: cMuted),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------
// DAILY CHALLENGE
// ---------------------------------------------------------------------
class DailyChallengeScreen extends StatefulWidget {
  const DailyChallengeScreen({super.key});

  @override
  State<DailyChallengeScreen> createState() => _DailyChallengeScreenState();
}

class _DailyChallengeScreenState extends State<DailyChallengeScreen> {
  List<String> done = [];
  int offset = 0;

  String get todayKey {
    final d = DateTime.now();
    return '${d.year}-${d.month}-${d.day}';
  }

  int get dayOfYear {
    final d = DateTime.now();
    return d.difference(DateTime(d.year, 1, 1)).inDays;
  }

  String get challenge =>
      dailyChallenges[(dayOfYear + offset) % dailyChallenges.length];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => done = prefs.getStringList('challenge_done') ?? []);
  }

  Future<void> markDone() async {
    if (done.contains(todayKey)) return;
    final prefs = await SharedPreferences.getInstance();
    done.add(todayKey);
    await prefs.setStringList('challenge_done', done);
    await recordActivity();
    if (!mounted) return;
    setState(() {});
    showSnack(context, 'Challenge completed!');
  }

  @override
  Widget build(BuildContext context) {
    final finishedToday = done.contains(todayKey);
    return Scaffold(
      appBar: AppBar(title: const Text('Daily Challenge')),
      body: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: kGradient,
              borderRadius: BorderRadius.circular(26),
            ),
            child: Column(
              children: [
                const Icon(Icons.flag_rounded, color: Colors.white, size: 40),
                const SizedBox(height: 14),
                Text(
                  challenge,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    height: 1.35,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          GradientButton(
            label: finishedToday ? 'Done for today' : 'I did it!',
            icon: Icons.check_rounded,
            onPressed: finishedToday ? null : markDone,
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: () => setState(() => offset++),
            icon: const Icon(Icons.shuffle_rounded),
            label: const Text('Another idea'),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: softCard(18),
            child: Row(
              children: [
                const Icon(Icons.emoji_events_rounded, color: kTeal),
                const SizedBox(width: 12),
                Text('${done.length} challenges completed',
                    style: TextStyle(
                        color: cText, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}