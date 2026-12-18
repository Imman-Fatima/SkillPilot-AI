import 'dart:io';
import 'package:flutter/material.dart';
import 'app_stats.dart';
import 'app_theme.dart';
import 'skill_data.dart';
import 'tools_common.dart';

// ---------------------------------------------------------------------
// PLANT GUIDE
// ---------------------------------------------------------------------
class PlantGuideScreen extends StatelessWidget {
  const PlantGuideScreen({super.key});

  Widget row(IconData icon, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: kTeal),
        const SizedBox(width: 10),
        SizedBox(
          width: 58,
          child: Text(label,
              style: TextStyle(
                  color: cMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700)),
        ),
        Expanded(
          child: Text(value,
              style: TextStyle(color: cText, fontSize: 13.5, height: 1.35)),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Plant Guide')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          for (final p in plants)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: softCard(18),
              child: Theme(
                data: Theme.of(context)
                    .copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18)),
                  collapsedShape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18)),
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: cSoft,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(Icons.eco_rounded,
                        color: kTeal, size: 22),
                  ),
                  title: Text(p.name,
                      style: TextStyle(
                          color: cText, fontWeight: FontWeight.w800)),
                  children: [
                    row(Icons.wb_sunny_outlined, 'Sun', p.sun),
                    row(Icons.water_drop_outlined, 'Water', p.water),
                    row(Icons.landscape_outlined, 'Soil', p.soil),
                    row(Icons.calendar_month_outlined, 'Sow', p.sow),
                    row(Icons.lightbulb_outline_rounded, 'Tip', p.tip),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton.icon(
                        onPressed: () async {
                          final list = await loadJsonList('my_garden');
                          list.add({
                            'name': p.name,
                            'every': p.waterEveryDays,
                            'planted': DateTime.now().toIso8601String(),
                            'lastWatered': DateTime.now().toIso8601String(),
                            'photo': null,
                          });
                          await saveJsonList('my_garden', list);
                          if (context.mounted) {
                            showSnack(context, '${p.name} added to My Garden');
                          }
                        },
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Add to My Garden'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------
// MY GARDEN
// ---------------------------------------------------------------------
class MyGardenScreen extends StatefulWidget {
  const MyGardenScreen({super.key});

  @override
  State<MyGardenScreen> createState() => _MyGardenScreenState();
}

class _MyGardenScreenState extends State<MyGardenScreen> {
  List<Map<String, dynamic>> garden = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final list = await loadJsonList('my_garden');
    if (!mounted) return;
    setState(() {
      garden = list;
      loading = false;
    });
  }

  int daysUntilWater(Map<String, dynamic> p) {
    final last = DateTime.tryParse('${p['lastWatered']}') ?? DateTime.now();
    final every = (p['every'] as num?)?.toInt() ?? 3;
    final due = DateTime(last.year, last.month, last.day)
        .add(Duration(days: every));
    final today = DateTime.now();
    return due.difference(DateTime(today.year, today.month, today.day)).inDays;
  }

  Future<void> waterNow(int i) async {
    setState(() => garden[i]['lastWatered'] = DateTime.now().toIso8601String());
    await saveJsonList('my_garden', garden);
    await recordActivity();
    if (mounted) showSnack(context, '${garden[i]['name']} watered');
  }

  Future<void> remove(int i) async {
    final name = garden[i]['name'];
    setState(() => garden.removeAt(i));
    await saveJsonList('my_garden', garden);
    if (mounted) showSnack(context, '$name removed');
  }

  Future<void> addPlant() async {
    final nameController = TextEditingController();
    String? photo;
    int every = 3;
    String? chosen;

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
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Add a plant',
                    style: TextStyle(
                        color: cText,
                        fontSize: 18,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final p in plants)
                      ChoiceChip(
                        label: Text(p.name),
                        selected: chosen == p.name,
                        selectedColor: kTeal,
                        labelStyle: TextStyle(
                          color: chosen == p.name ? Colors.white : cText,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) => setSheet(() {
                          chosen = p.name;
                          nameController.text = p.name;
                          every = p.waterEveryDays;
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: nameController,
                  style: TextStyle(color: cText),
                  decoration: toolInput('Plant name'),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Text('Water every $every days',
                          style: TextStyle(
                              color: cText, fontWeight: FontWeight.w700)),
                    ),
                    IconButton.filledTonal(
                      onPressed: every > 1 ? () => setSheet(() => every--) : null,
                      icon: const Icon(Icons.remove_rounded),
                    ),
                    IconButton.filledTonal(
                      onPressed:
                      every < 30 ? () => setSheet(() => every++) : null,
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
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
                  label: 'Add to My Garden',
                  icon: Icons.check_rounded,
                  onPressed: () {
                    if (nameController.text.trim().isEmpty) return;
                    Navigator.pop(sheetContext, true);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final name = nameController.text.trim();
    if (ok == true && name.isNotEmpty) {
      garden.add({
        'name': name,
        'every': every,
        'planted': DateTime.now().toIso8601String(),
        'lastWatered': DateTime.now().toIso8601String(),
        'photo': photo,
      });
      await saveJsonList('my_garden', garden);
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Garden')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: addPlant,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add plant'),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : garden.isEmpty
          ? emptyState(Icons.local_florist_rounded,
          'Your garden is empty.\nTap "Add plant" to start.')
          : ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
        children: [
          for (int i = 0; i < garden.length; i++) plantCard(i),
        ],
      ),
    );
  }

  Widget plantCard(int i) {
    final p = garden[i];
    final left = daysUntilWater(p);
    final overdue = left < 0;
    final dueToday = left == 0;
    final String status = overdue
        ? 'Water overdue by ${-left} day${-left == 1 ? '' : 's'}'
        : dueToday
        ? 'Water today'
        : 'Water in $left day${left == 1 ? '' : 's'}';
    final photo = p['photo'] as String?;
    final hasPhoto = photo != null && File(photo).existsSync();
    final planted = DateTime.tryParse('${p['planted']}') ?? DateTime.now();
    final age = DateTime.now().difference(planted).inDays;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: softCard(20),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Container(
              height: 76,
              width: 76,
              color: cSoft,
              child: hasPhoto
                  ? Image.file(File(photo), fit: BoxFit.cover)
                  : const Icon(Icons.local_florist_rounded,
                  color: kTeal, size: 34),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${p['name']}',
                    style: TextStyle(
                        color: cText,
                        fontSize: 16,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 3),
                Text('Planted $age days ago',
                    style: TextStyle(color: cMuted, fontSize: 11.5)),
                const SizedBox(height: 7),
                Row(
                  children: [
                    Icon(
                      overdue || dueToday
                          ? Icons.water_drop_rounded
                          : Icons.water_drop_outlined,
                      size: 16,
                      color: overdue
                          ? const Color(0xFFE5484D)
                          : dueToday
                          ? kTeal
                          : cMuted,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(status,
                          style: TextStyle(
                              color: overdue
                                  ? const Color(0xFFE5484D)
                                  : cText,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Column(
            children: [
              IconButton.filled(
                tooltip: 'Water now',
                onPressed: () => waterNow(i),
                icon: const Icon(Icons.water_drop_rounded, size: 20),
              ),
              IconButton(
                tooltip: 'Remove',
                onPressed: () => remove(i),
                icon: Icon(Icons.delete_outline_rounded, color: cMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------
// SEASON CALENDAR + COMPOST
// ---------------------------------------------------------------------
class SeasonCalendarScreen extends StatefulWidget {
  const SeasonCalendarScreen({super.key});

  @override
  State<SeasonCalendarScreen> createState() => _SeasonCalendarScreenState();
}

class _SeasonCalendarScreenState extends State<SeasonCalendarScreen> {
  int month = DateTime.now().month;

  static const names = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];

  @override
  Widget build(BuildContext context) {
    final tasks = seasonCalendar[month] ?? [];
    return Scaffold(
      appBar: AppBar(title: const Text('Season Calendar')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (int m = 1; m <= 12; m++)
                ChoiceChip(
                  label: Text(names[m - 1]),
                  selected: month == m,
                  selectedColor: kTeal,
                  labelStyle: TextStyle(
                    color: month == m ? Colors.white : cText,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) => setState(() => month = m),
                ),
            ],
          ),
          sectionLabel('To do this month'),
          for (final t in tasks)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: softCard(16),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_outline_rounded,
                      color: kTeal, size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(t,
                        style: TextStyle(
                            color: cText, fontSize: 14.5, height: 1.35)),
                  ),
                ],
              ),
            ),
          sectionLabel('Compost tips'),
          for (final t in compostTips)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Icon(Icons.circle, size: 7, color: kTeal),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(t,
                        style: TextStyle(
                            color: cText, fontSize: 14, height: 1.45)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}