import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_stats.dart';
import 'app_theme.dart';

// ---------------------------------------------------------------------
// AI helpers (Gemini through Firebase AI Logic, same model as Cortex)
// ---------------------------------------------------------------------
const String toolsModelName = 'gemini-3.5-flash-lite';

Future<String> askAi(String prompt) async {
  try {
    final model =
    FirebaseAI.googleAI().generativeModel(model: toolsModelName);
    final response = await model.generateContent([Content.text(prompt)]);
    final text = response.text?.trim() ?? '';
    return text.isEmpty ? 'No answer received. Please try again.' : text;
  } catch (e) {
    debugPrint('AI ERROR: $e');
    return 'Could not get an answer. Please check your internet and try again.';
  }
}

Future<String> askAiImage(String prompt, String path) async {
  try {
    final model =
    FirebaseAI.googleAI().generativeModel(model: toolsModelName);
    final bytes = await File(path).readAsBytes();
    final response = await model.generateContent([
      Content.multi([
        TextPart(prompt),
        InlineDataPart('image/jpeg', bytes),
      ]),
    ]);
    final text = response.text?.trim() ?? '';
    return text.isEmpty ? 'No answer received. Please try again.' : text;
  } catch (e) {
    debugPrint('AI IMAGE ERROR: $e');
    return 'Could not analyse the photo. Please check your internet and try again.';
  }
}

Future<String?> pickImagePath() async {
  try {
    final result = await FilePicker.pickFiles(type: FileType.image);
    if (result.isEmpty) return null;
    return result.first.path;
  } catch (_) {
    return null;
  }
}

// ---------------------------------------------------------------------
// Small storage helpers
// ---------------------------------------------------------------------
Future<List<Map<String, dynamic>>> loadJsonList(String key) async {
  final prefs = await SharedPreferences.getInstance();
  final raw = prefs.getString(key);
  if (raw == null || raw.isEmpty) return [];
  try {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  } catch (_) {
    return [];
  }
}

Future<void> saveJsonList(String key, List<Map<String, dynamic>> list) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(key, jsonEncode(list));
  statsTick.value++;
}

const String completedLessonsKey = 'skillpilot_completed_lessons_v1';

Future<List<String>> loadCompletedLessons() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getStringList(completedLessonsKey) ?? <String>[];
}

Future<void> markLessonCompleted(String title) async {
  final prefs = await SharedPreferences.getInstance();
  final list = prefs.getStringList(completedLessonsKey) ?? <String>[];
  if (!list.contains(title)) {
    list.add(title);
    await prefs.setStringList(completedLessonsKey, list);
    await recordActivity();
  }
  statsTick.value++;
}

Future<int> getCounter(String key) async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getInt(key) ?? 0;
}

Future<void> incrementCounter(String key) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setInt(key, (prefs.getInt(key) ?? 0) + 1);
  statsTick.value++;
}

// ---------------------------------------------------------------------
// Shared widgets
// ---------------------------------------------------------------------
Widget sectionLabel(String text) => Padding(
  padding: const EdgeInsets.only(top: 6, bottom: 10),
  child: Text(
    text.toUpperCase(),
    style: TextStyle(
      color: cMuted,
      fontSize: 11,
      fontWeight: FontWeight.w800,
      letterSpacing: 1.2,
    ),
  ),
);

Widget emptyState(IconData icon, String text) => Center(
  child: Padding(
    padding: const EdgeInsets.all(30),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 62, color: cMuted),
        const SizedBox(height: 12),
        Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: cText,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  ),
);

InputDecoration toolInput(String label, {String? hint}) {
  OutlineInputBorder border(Color c) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: c),
  );
  return InputDecoration(
    labelText: label,
    hintText: hint,
    labelStyle: TextStyle(color: cMuted),
    filled: true,
    fillColor: cCard,
    border: border(cBorder),
    enabledBorder: border(cBorder),
    focusedBorder: border(kTeal),
  );
}

void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
  );
}

Widget infoChip(String text, {IconData? icon}) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
  decoration: BoxDecoration(
    color: cSoft,
    borderRadius: BorderRadius.circular(20),
  ),
  child: Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (icon != null) ...[
        Icon(icon, size: 13, color: kTeal),
        const SizedBox(width: 4),
      ],
      Text(
        text,
        style: TextStyle(
          color: cText,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    ],
  ),
);

/// Result card used by AI screens, with a "Save as note" button.
class AiAnswerCard extends StatelessWidget {
  const AiAnswerCard({
    super.key,
    required this.text,
    required this.noteSubject,
    required this.noteTitle,
  });

  final String text;
  final String noteSubject;
  final String noteTitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: softCard(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome_rounded, color: kTeal, size: 20),
              const SizedBox(width: 8),
              Text('Cortex',
                  style: TextStyle(
                      color: cText, fontWeight: FontWeight.w800, fontSize: 14)),
            ],
          ),
          const SizedBox(height: 12),
          SelectableText(
            text,
            style: TextStyle(color: cText, fontSize: 14.5, height: 1.5),
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () async {
                await saveNoteFromText(
                  subject: noteSubject,
                  title: noteTitle,
                  content: text,
                );
                if (context.mounted) showSnack(context, 'Saved to Notes');
              },
              icon: const Icon(Icons.bookmark_add_outlined, size: 18),
              label: const Text('Save as note'),
            ),
          ),
        ],
      ),
    );
  }
}

/// One reusable screen for "pick a photo, ask Cortex about it".
class AiPhotoScreen extends StatefulWidget {
  const AiPhotoScreen({
    super.key,
    required this.title,
    required this.icon,
    required this.prompt,
    required this.buttonLabel,
    required this.noteSubject,
  });

  final String title;
  final IconData icon;
  final String prompt;
  final String buttonLabel;
  final String noteSubject;

  @override
  State<AiPhotoScreen> createState() => _AiPhotoScreenState();
}

class _AiPhotoScreenState extends State<AiPhotoScreen> {
  String? photo;
  String? answer;
  bool loading = false;

  Future<void> choose() async {
    final path = await pickImagePath();
    if (path != null && mounted) {
      setState(() {
        photo = path;
        answer = null;
      });
    }
  }

  Future<void> analyse() async {
    if (photo == null || loading) return;
    setState(() => loading = true);
    final result = await askAiImage(widget.prompt, photo!);
    await recordActivity();
    if (!mounted) return;
    setState(() {
      answer = result;
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          GestureDetector(
            onTap: choose,
            child: Container(
              height: 230,
              decoration: softCard(22),
              clipBehavior: Clip.antiAlias,
              child: photo == null
                  ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(widget.icon, size: 54, color: kTeal),
                  const SizedBox(height: 10),
                  Text('Tap to choose a photo',
                      style: TextStyle(
                          color: cMuted, fontWeight: FontWeight.w600)),
                ],
              )
                  : Image.file(File(photo!),
                  fit: BoxFit.cover, width: double.infinity),
            ),
          ),
          const SizedBox(height: 18),
          GradientButton(
            label: widget.buttonLabel,
            icon: Icons.auto_awesome_rounded,
            loading: loading,
            onPressed: photo == null ? null : analyse,
          ),
          if (photo != null)
            TextButton(onPressed: choose, child: const Text('Choose another')),
          if (answer != null) ...[
            const SizedBox(height: 14),
            AiAnswerCard(
              text: answer!,
              noteSubject: widget.noteSubject,
              noteTitle: widget.title,
            ),
          ],
        ],
      ),
    );
  }
}