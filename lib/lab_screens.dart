import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_stats.dart';
import 'app_theme.dart';
import 'skill_data.dart';
import 'tools_common.dart';

// ---------------------------------------------------------------------
// EXPERIMENTS
// ---------------------------------------------------------------------
class ExperimentsScreen extends StatelessWidget {
  const ExperimentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Experiments')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          for (final e in experiments)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: softCard(18),
              child: Material(
                type: MaterialType.transparency,
                child: ListTile(
                  contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18)),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => ExperimentDetailScreen(experiment: e)),
                  ),
                  leading: Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: cSoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.science_rounded,
                        color: kTeal, size: 22),
                  ),
                  title: Text(e.title,
                      style: TextStyle(
                          color: cText, fontWeight: FontWeight.w800)),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(e.aim,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: cMuted, fontSize: 12)),
                  ),
                  trailing: Icon(Icons.chevron_right_rounded, color: cMuted),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class ExperimentDetailScreen extends StatefulWidget {
  const ExperimentDetailScreen({super.key, required this.experiment});
  final Experiment experiment;

  @override
  State<ExperimentDetailScreen> createState() =>
      _ExperimentDetailScreenState();
}

class _ExperimentDetailScreenState extends State<ExperimentDetailScreen> {
  final List<List<TextEditingController>> cells = [];
  final Set<int> doneSteps = {};
  bool loading = true;
  bool reporting = false;
  String? report;

  Experiment get e => widget.experiment;
  String get obsKey => 'obs_${e.id}';

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    for (final row in cells) {
      for (final c in row) {
        c.dispose();
      }
    }
    super.dispose();
  }

  List<TextEditingController> newRow([List<String>? values]) {
    return List.generate(
      e.columns.length,
          (i) => TextEditingController(
          text: values != null && i < values.length ? values[i] : ''),
    );
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(obsKey);
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        for (final r in decoded) {
          cells.add(newRow((r as List<dynamic>).map((x) => '$x').toList()));
        }
      } catch (_) {}
    }
    if (cells.isEmpty) {
      cells.add(newRow());
      cells.add(newRow());
    }
    if (!mounted) return;
    setState(() => loading = false);
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    final data = [
      for (final row in cells) [for (final c in row) c.text]
    ];
    await prefs.setString(obsKey, jsonEncode(data));
  }

  Future<void> makeReport() async {
    if (reporting) return;
    setState(() => reporting = true);
    final table = StringBuffer(e.columns.join(' | '));
    for (final row in cells) {
      if (row.every((c) => c.text.trim().isEmpty)) continue;
      table.write('\n${row.map((c) => c.text.trim()).join(' | ')}');
    }
    final prompt =
        'You are a chemistry lab tutor. Write a short, neat lab report for a '
        'student in plain text without markdown symbols. Use these headings: '
        'Aim, Apparatus, Procedure, Observations, Calculations (only if relevant), '
        'Result, Precautions.\n'
        'Experiment: ${e.title}\nAim: ${e.aim}\n'
        'Apparatus: ${e.apparatus.join(', ')}\n'
        'Steps: ${e.steps.join(' ')}\n'
        'Student observations (table):\n$table\n'
        'If the observations are empty, say that the student must fill them in.';
    final result = await askAi(prompt);
    await recordActivity();
    if (!mounted) return;
    setState(() {
      report = result;
      reporting = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(e.title)),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: softCard(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Aim',
                    style: TextStyle(
                        color: cMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(e.aim,
                    style: TextStyle(
                        color: cText, fontSize: 14.5, height: 1.4)),
              ],
            ),
          ),
          sectionLabel('Apparatus'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [for (final a in e.apparatus) infoChip(a)],
          ),
          sectionLabel('Procedure'),
          for (int i = 0; i < e.steps.length; i++)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: softCard(14),
              child: CheckboxListTile(
                value: doneSteps.contains(i),
                activeColor: kTeal,
                controlAffinity: ListTileControlAffinity.leading,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                onChanged: (v) => setState(() {
                  if (v == true) {
                    doneSteps.add(i);
                  } else {
                    doneSteps.remove(i);
                  }
                }),
                title: Text(e.steps[i],
                    style: TextStyle(
                        color: cText,
                        fontSize: 14,
                        height: 1.35,
                        decoration: doneSteps.contains(i)
                            ? TextDecoration.lineThrough
                            : null)),
              ),
            ),
          sectionLabel('Observation table'),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Column(
              children: [
                Row(
                  children: [
                    for (final c in e.columns)
                      SizedBox(
                        width: 112,
                        child: Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Text(c,
                              style: TextStyle(
                                  color: cText,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800)),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                for (final row in cells)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        for (final c in row)
                          SizedBox(
                            width: 112,
                            child: Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: TextField(
                                controller: c,
                                onChanged: (_) => save(),
                                style: TextStyle(
                                    color: cText, fontSize: 13),
                                decoration: InputDecoration(
                                  isDense: true,
                                  filled: true,
                                  fillColor: cCard,
                                  contentPadding:
                                  const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 11),
                                  border: OutlineInputBorder(
                                    borderRadius:
                                    BorderRadius.circular(10),
                                    borderSide:
                                    BorderSide(color: cBorder),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius:
                                    BorderRadius.circular(10),
                                    borderSide:
                                    BorderSide(color: cBorder),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Row(
            children: [
              TextButton.icon(
                onPressed: () {
                  setState(() => cells.add(newRow()));
                  save();
                },
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add row'),
              ),
              if (cells.length > 1)
                TextButton.icon(
                  onPressed: () {
                    final removed = cells.removeLast();
                    for (final c in removed) {
                      c.dispose();
                    }
                    setState(() {});
                    save();
                  },
                  icon: const Icon(Icons.remove_rounded),
                  label: const Text('Remove row'),
                ),
            ],
          ),
          const SizedBox(height: 10),
          GradientButton(
            label: 'Generate Lab Report (AI)',
            icon: Icons.description_rounded,
            loading: reporting,
            onPressed: makeReport,
          ),
          if (report != null) ...[
            const SizedBox(height: 16),
            AiAnswerCard(
              text: report!,
              noteSubject: 'Laboratory',
              noteTitle: 'Lab report: ${e.title}',
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------
// LAB QUIZ (symbols / viva)
// ---------------------------------------------------------------------
class LabQuizScreen extends StatefulWidget {
  const LabQuizScreen({super.key, required this.title, required this.items});
  final String title;
  final List<QuizItem> items;

  @override
  State<LabQuizScreen> createState() => _LabQuizScreenState();
}

class _LabQuizScreenState extends State<LabQuizScreen> {
  late List<List<int>> orders;
  int current = 0;
  int? picked;
  int score = 0;
  bool finished = false;

  @override
  void initState() {
    super.initState();
    orders = [
      for (final q in widget.items)
        (List<int>.generate(q.options.length, (i) => i)..shuffle()),
    ];
  }

  Future<void> next() async {
    if (current < widget.items.length - 1) {
      setState(() {
        current++;
        picked = null;
      });
    } else {
      await addQuizResult('Lab: ${widget.title}', score, widget.items.length);
      await recordActivity();
      if (mounted) setState(() => finished = true);
    }
  }

  void restart() {
    setState(() {
      orders = [
        for (final q in widget.items)
          (List<int>.generate(q.options.length, (i) => i)..shuffle()),
      ];
      current = 0;
      picked = null;
      score = 0;
      finished = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (finished) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.emoji_events_rounded,
                    size: 80, color: kTeal),
                const SizedBox(height: 14),
                Text('$score / ${widget.items.length}',
                    style: TextStyle(
                        color: cText,
                        fontSize: 38,
                        fontWeight: FontWeight.w900)),
                const SizedBox(height: 26),
                GradientButton(
                    label: 'Try again',
                    icon: Icons.refresh_rounded,
                    onPressed: restart),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Done'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final q = widget.items[current];
    final order = orders[current];
    final correctPos = order.indexOf(q.answer);

    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Question ${current + 1} / ${widget.items.length}',
                style: TextStyle(
                    color: cMuted, fontWeight: FontWeight.w800, fontSize: 12)),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: (current + 1) / widget.items.length,
                minHeight: 7,
                backgroundColor: cSoft,
                valueColor: const AlwaysStoppedAnimation<Color>(kTeal),
              ),
            ),
            const SizedBox(height: 22),
            Text(q.question,
                style: TextStyle(
                    color: cText,
                    fontSize: 19,
                    height: 1.35,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 20),
            for (int i = 0; i < order.length; i++)
              GestureDetector(
                onTap: () {
                  if (picked != null) return;
                  setState(() {
                    picked = i;
                    if (i == correctPos) score++;
                  });
                },
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: picked == null
                        ? cCard
                        : i == correctPos
                        ? const Color(0xFF2F9E6E).withAlpha(35)
                        : i == picked
                        ? const Color(0xFFE5484D).withAlpha(30)
                        : cCard,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: picked == null
                          ? cBorder
                          : i == correctPos
                          ? const Color(0xFF2F9E6E)
                          : i == picked
                          ? const Color(0xFFE5484D)
                          : cBorder,
                      width: picked != null && (i == correctPos || i == picked)
                          ? 2
                          : 1,
                    ),
                  ),
                  child: Text(q.options[order[i]],
                      style: TextStyle(color: cText, fontSize: 15)),
                ),
              ),
            const Spacer(),
            GradientButton(
              label: current == widget.items.length - 1 ? 'Finish' : 'Next',
              onPressed: picked == null ? null : next,
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
// LAB CALCULATORS
// ---------------------------------------------------------------------
class LabCalculatorScreen extends StatefulWidget {
  const LabCalculatorScreen({super.key});

  @override
  State<LabCalculatorScreen> createState() => _LabCalculatorScreenState();
}

class _LabCalculatorScreenState extends State<LabCalculatorScreen> {
  int mode = 0;
  final List<TextEditingController> c =
  List.generate(4, (_) => TextEditingController());
  String result = '';

  static const converters = [
    'mL to L',
    'L to mL',
    'mg to g',
    'g to mg',
    'g to kg',
    'kg to g',
    'C to F',
    'F to C',
  ];
  String converter = converters.first;

  @override
  void dispose() {
    for (final x in c) {
      x.dispose();
    }
    super.dispose();
  }

  double? read(int i) => double.tryParse(c[i].text.trim());

  String fmt(double v) {
    if (v.isNaN || v.isInfinite) return 'Cannot calculate';
    var t = v.toStringAsFixed(4);
    while (t.contains('.') && (t.endsWith('0') || t.endsWith('.'))) {
      t = t.substring(0, t.length - 1);
    }
    return t;
  }

  void setMode(int m) {
    setState(() {
      mode = m;
      result = '';
      for (final x in c) {
        x.clear();
      }
    });
  }

  void calculate() {
    FocusScope.of(context).unfocus();
    final v = List<double?>.generate(4, read);
    String out = '';

    if (mode == 0) {
      // C1 V1 = C2 V2 : leave exactly one empty
      final empty = [for (int i = 0; i < 4; i++) if (v[i] == null) i];
      if (empty.length != 1) {
        out = 'Leave exactly one box empty.';
      } else {
        final c1 = v[0], v1 = v[1], c2 = v[2], v2 = v[3];
        switch (empty.first) {
          case 0:
            out = 'C1 = ${fmt(c2! * v2! / v1!)}';
          case 1:
            out = 'V1 = ${fmt(c2! * v2! / c1!)}';
          case 2:
            out = 'C2 = ${fmt(c1! * v1! / v2!)}';
          default:
            out = 'V2 = ${fmt(c1! * v1! / c2!)}';
        }
      }
    } else if (mode == 1) {
      // Molarity = mass / (molar mass x volume) : leave exactly one empty
      final empty = [for (int i = 0; i < 4; i++) if (v[i] == null) i];
      if (empty.length != 1) {
        out = 'Leave exactly one box empty.';
      } else {
        final m = v[0], mass = v[1], mm = v[2], vol = v[3];
        switch (empty.first) {
          case 0:
            out = 'Molarity = ${fmt(mass! / (mm! * vol!))} M';
          case 1:
            out = 'Mass needed = ${fmt(m! * mm! * vol!)} g';
          case 2:
            out = 'Molar mass = ${fmt(mass! / (m! * vol!))} g/mol';
          default:
            out = 'Volume = ${fmt(mass! / (m! * mm!))} L';
        }
      }
    } else {
      final x = v[0];
      if (x == null) {
        out = 'Enter a value.';
      } else {
        switch (converter) {
          case 'mL to L':
            out = '${fmt(x / 1000)} L';
          case 'L to mL':
            out = '${fmt(x * 1000)} mL';
          case 'mg to g':
            out = '${fmt(x / 1000)} g';
          case 'g to mg':
            out = '${fmt(x * 1000)} mg';
          case 'g to kg':
            out = '${fmt(x / 1000)} kg';
          case 'kg to g':
            out = '${fmt(x * 1000)} g';
          case 'C to F':
            out = '${fmt(x * 9 / 5 + 32)} F';
          default:
            out = '${fmt((x - 32) * 5 / 9)} C';
        }
      }
    }
    setState(() => result = out);
  }

  Widget numberField(int i, String label) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      controller: c[i],
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: TextStyle(color: cText),
      decoration: toolInput(label),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final fields = <Widget>[];
    String hint = '';
    if (mode == 0) {
      hint = 'C1 x V1 = C2 x V2. Leave the unknown box empty.';
      fields.addAll([
        numberField(0, 'C1 (starting concentration)'),
        numberField(1, 'V1 (starting volume)'),
        numberField(2, 'C2 (final concentration)'),
        numberField(3, 'V2 (final volume)'),
      ]);
    } else if (mode == 1) {
      hint = 'Molarity = mass / (molar mass x volume). Leave the unknown empty.';
      fields.addAll([
        numberField(0, 'Molarity (mol/L)'),
        numberField(1, 'Mass (g)'),
        numberField(2, 'Molar mass (g/mol)'),
        numberField(3, 'Volume (L)'),
      ]);
    } else {
      fields.addAll([
        numberField(0, 'Value'),
        DropdownButtonFormField<String>(
          initialValue: converter,
          dropdownColor: cCard,
          style: TextStyle(color: cText, fontSize: 16),
          decoration: toolInput('Convert'),
          items: [
            for (final cv in converters)
              DropdownMenuItem(value: cv, child: Text(cv)),
          ],
          onChanged: (v) => setState(() => converter = v ?? converter),
        ),
        const SizedBox(height: 12),
      ]);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Lab Calculators')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 0, label: Text('Dilution')),
                ButtonSegment(value: 1, label: Text('Molarity')),
                ButtonSegment(value: 2, label: Text('Convert')),
              ],
              selected: {mode},
              onSelectionChanged: (s) => setMode(s.first),
            ),
          ),
          const SizedBox(height: 18),
          if (hint.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(hint,
                  style: TextStyle(color: cMuted, fontSize: 12.5)),
            ),
          ...fields,
          const SizedBox(height: 6),
          GradientButton(
            label: 'Calculate',
            icon: Icons.calculate_rounded,
            onPressed: calculate,
          ),
          if (result.isNotEmpty) ...[
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: softCard(20),
              child: Text(result,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: kTeal, fontSize: 24, fontWeight: FontWeight.w900)),
            ),
          ],
        ],
      ),
    );
  }
}
