import 'dart:convert';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/material.dart';
import 'app_stats.dart';
import 'app_theme.dart';

/// Generates a multiple-choice quiz on any topic using Gemini.
class AiQuizScreen extends StatefulWidget {
  const AiQuizScreen({super.key});

  @override
  State<AiQuizScreen> createState() => _AiQuizScreenState();
}

class _AiQuizScreenState extends State<AiQuizScreen> {
  final TextEditingController topicController = TextEditingController();

  final GenerativeModel model = FirebaseAI.googleAI().generativeModel(
    model: 'gemini-3.5-flash-lite',
  );

  static const List<String> suggestions = [
    'Cooking safety',
    'Gardening basics',
    'Art & colours',
    'Lab safety',
    'Study techniques',
  ];

  int questionCount = 5;
  bool loading = false;
  String? error;

  List<Map<String, dynamic>> questions = [];
  int current = 0;
  int? picked;
  int score = 0;
  bool finished = false;
  String topic = '';

  @override
  void dispose() {
    topicController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> parseQuestions(String raw) {
    var text = raw.trim();
    final start = text.indexOf('[');
    final end = text.lastIndexOf(']');
    if (start == -1 || end == -1 || end <= start) {
      throw const FormatException('No JSON array found');
    }
    text = text.substring(start, end + 1);
    final decoded = jsonDecode(text) as List<dynamic>;
    final out = <Map<String, dynamic>>[];
    for (final item in decoded) {
      final map = Map<String, dynamic>.from(item as Map);
      final options =
      (map['options'] as List<dynamic>).map((e) => e.toString()).toList();
      final answer = (map['answer'] as num).toInt();
      if (options.length < 2 || answer < 0 || answer >= options.length) {
        continue;
      }
      out.add({
        'question': map['question'].toString(),
        'options': options,
        'answer': answer,
      });
    }
    if (out.isEmpty) throw const FormatException('Empty quiz');
    return out;
  }

  Future<void> generate() async {
    final text = topicController.text.trim();
    if (text.isEmpty || loading) return;
    FocusScope.of(context).unfocus();
    setState(() {
      loading = true;
      error = null;
    });

    final prompt = '''
Create exactly $questionCount multiple-choice quiz questions about: "$text".
Each question must have exactly 4 options and only one correct answer.
Return ONLY a JSON array, with no extra text and no markdown, like:
[{"question":"...","options":["A","B","C","D"],"answer":0}]
"answer" is the zero-based index of the correct option.
''';

    try {
      final response = await model.generateContent([Content.text(prompt)]);
      final raw = response.text ?? '';
      final parsed = parseQuestions(raw);
      if (!mounted) return;
      setState(() {
        questions = parsed;
        topic = text;
        current = 0;
        picked = null;
        score = 0;
        finished = false;
        loading = false;
      });
    } catch (e) {
      debugPrint('AI QUIZ ERROR: $e');
      if (!mounted) return;
      setState(() {
        loading = false;
        error = 'Could not create the quiz. Please try again.';
      });
    }
  }

  void choose(int index) {
    if (picked != null) return;
    final correct = questions[current]['answer'] as int;
    setState(() {
      picked = index;
      if (index == correct) score++;
    });
  }

  Future<void> next() async {
    if (current < questions.length - 1) {
      setState(() {
        current++;
        picked = null;
      });
    } else {
      await addQuizResult('AI: $topic', score, questions.length);
      await recordActivity();
      if (mounted) setState(() => finished = true);
    }
  }

  void newQuiz() {
    setState(() {
      questions = [];
      finished = false;
      picked = null;
      topicController.clear();
    });
  }

  // ---------------- UI ----------------

  Widget buildSetup() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: kGradient,
            borderRadius: BorderRadius.circular(24),
          ),
          child: const Row(
            children: [
              Icon(Icons.auto_awesome_rounded, color: kGold, size: 34),
              SizedBox(width: 14),
              Expanded(
                child: Text('AI Quiz Maker',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        TextField(
          controller: topicController,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => generate(),
          decoration: InputDecoration(
            hintText: 'Enter any topic',
            prefixIcon: const Icon(Icons.search_rounded),
            filled: true,
            fillColor: cCard,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: cBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: cBorder),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final s in suggestions)
              ActionChip(
                label: Text(s),
                backgroundColor: cSoft,
                side: BorderSide.none,
                labelStyle: TextStyle(
                    color: cText, fontWeight: FontWeight.w700, fontSize: 12),
                onPressed: () => setState(() => topicController.text = s),
              ),
          ],
        ),
        const SizedBox(height: 22),
        Text('Questions',
            style: TextStyle(
                color: cMuted,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1)),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<int>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 5, label: Text('5')),
              ButtonSegment(value: 10, label: Text('10')),
              ButtonSegment(value: 15, label: Text('15')),
            ],
            selected: {questionCount},
            onSelectionChanged: (v) => setState(() => questionCount = v.first),
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: 14),
          Text(error!,
              style: const TextStyle(
                  color: Color(0xFFE5484D), fontWeight: FontWeight.w600)),
        ],
        const SizedBox(height: 24),
        GradientButton(
          label: 'Generate Quiz',
          icon: Icons.bolt_rounded,
          loading: loading,
          onPressed: generate,
        ),
      ],
    );
  }

  Widget buildQuestion() {
    final q = questions[current];
    final options = q['options'] as List<String>;
    final correct = q['answer'] as int;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Question ${current + 1} / ${questions.length}',
                  style: TextStyle(
                      color: cMuted,
                      fontWeight: FontWeight.w800,
                      fontSize: 12)),
              const Spacer(),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: kGold.withAlpha(40),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('Score $score',
                    style: const TextStyle(
                        color: kGoldDark,
                        fontWeight: FontWeight.w900,
                        fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: (current + 1) / questions.length,
              minHeight: 7,
              backgroundColor: cSoft,
              valueColor: const AlwaysStoppedAnimation<Color>(kTeal),
            ),
          ),
          const SizedBox(height: 22),
          Text(q['question'] as String,
              style: TextStyle(
                  color: cText,
                  fontSize: 19,
                  height: 1.35,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 20),
          for (int i = 0; i < options.length; i++)
            GestureDetector(
              onTap: () => choose(i),
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: picked == null
                      ? cCard
                      : i == correct
                      ? const Color(0xFF2F9E6E).withAlpha(35)
                      : i == picked
                      ? const Color(0xFFE5484D).withAlpha(30)
                      : cCard,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: picked == null
                        ? cBorder
                        : i == correct
                        ? const Color(0xFF2F9E6E)
                        : i == picked
                        ? const Color(0xFFE5484D)
                        : cBorder,
                    width: picked != null && (i == correct || i == picked)
                        ? 2
                        : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(options[i],
                          style: TextStyle(color: cText, fontSize: 15)),
                    ),
                    if (picked != null && i == correct)
                      const Icon(Icons.check_circle_rounded,
                          color: Color(0xFF2F9E6E)),
                    if (picked != null && i == picked && i != correct)
                      const Icon(Icons.cancel_rounded,
                          color: Color(0xFFE5484D)),
                  ],
                ),
              ),
            ),
          const Spacer(),
          GradientButton(
            label: current == questions.length - 1 ? 'Finish' : 'Next',
            onPressed: picked == null ? null : next,
          ),
        ],
      ),
    );
  }

  Widget buildResult() {
    final percent = (score / questions.length * 100).round();
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: const BoxDecoration(
                gradient: kGoldGradient,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.emoji_events_rounded,
                  color: Colors.white, size: 54),
            ),
            const SizedBox(height: 20),
            Text('$score / ${questions.length}',
                style: TextStyle(
                    color: cText, fontSize: 38, fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            Text('$percent%  -  $topic',
                textAlign: TextAlign.center,
                style: TextStyle(color: cMuted, fontSize: 14)),
            const SizedBox(height: 28),
            GradientButton(
              label: 'New Quiz',
              icon: Icons.refresh_rounded,
              onPressed: newQuiz,
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI Quiz')),
      body: questions.isEmpty
          ? buildSetup()
          : finished
          ? buildResult()
          : buildQuestion(),
    );
  }
}
