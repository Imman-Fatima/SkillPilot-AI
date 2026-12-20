
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

class AcademicSummarizerV5Screen extends StatefulWidget {
  const AcademicSummarizerV5Screen({super.key});

  @override
  State<AcademicSummarizerV5Screen> createState() =>
      _AcademicSummarizerV5ScreenState();
}

class _AcademicSummarizerV5ScreenState
    extends State<AcademicSummarizerV5Screen> {
  static const String apiUrl = 'http://192.168.1.2:8001/summarize';

  final TextEditingController textController = TextEditingController();

  String summary = '';
  bool isLoading = false;
  String? errorMessage;

  @override
  void dispose() {
    textController.dispose();
    super.dispose();
  }

  Future<void> generateSummary() async {
    final inputText = textController.text.trim();

    if (inputText.length < 20) {
      setState(() {
        errorMessage = 'Please enter at least 20 characters.';
        summary = '';
      });
      return;
    }

    if (inputText.length > 30000) {
      setState(() {
        errorMessage = 'Text must not exceed 30,000 characters.';
        summary = '';
      });
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = null;
      summary = '';
    });

    try {
      final response = await http
          .post(
        Uri.parse(apiUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'text': inputText}),
      )
          .timeout(const Duration(minutes: 5));

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        if (!mounted) return;
        setState(() {
          summary = data['summary']?.toString() ?? '';
          if (summary.isEmpty) {
            errorMessage = 'The AI model returned an empty summary.';
          }
        });
      } else {
        throw Exception(
          data['detail']?.toString() ?? 'Unable to generate summary.',
        );
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        errorMessage =
        'Could not connect to the V5 AI server.\n'
            'Make sure the V5 API is running on port 8001.\n\n'
            'Details: $error';
      });
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> copySummary() async {
    if (summary.isEmpty) return;

    await Clipboard.setData(ClipboardData(text: summary));

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('AI summary copied successfully!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFF2F6FEB);
    const secondary = Color(0xFF6366F1);

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Academic Summarizer'),
        backgroundColor: const Color(0xFF25245A),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF25245A), primary, secondary],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.auto_awesome_rounded,
                    color: Colors.white,
                    size: 36,
                  ),
                  SizedBox(height: 14),
                  Text(
                    'Study Smarter with AI',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Turn lengthy academic notes and research text '
                        'into concise summaries using SkillPilot V5.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Your Academic Text',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: textController,
              minLines: 9,
              maxLines: 14,
              maxLength: 30000,
              decoration: InputDecoration(
                hintText:
                'Paste your lecture notes, research paper, '
                    'or academic content here...',
                alignLabelWithHint: true,
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: isLoading ? null : generateSummary,
                icon: isLoading
                    ? const SizedBox(
                  height: 19,
                  width: 19,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
                    : const Icon(Icons.auto_awesome_rounded),
                label: Text(
                  isLoading ? 'Generating Summary...' : 'Generate Summary',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
              ),
            ),
            if (errorMessage != null) ...[
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.red.withAlpha(15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.withAlpha(80)),
                ),
                child: Text(
                  errorMessage!,
                  style: const TextStyle(
                    color: Colors.red,
                    height: 1.5,
                  ),
                ),
              ),
            ],
            if (summary.isNotEmpty) ...[
              const SizedBox(height: 25),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'AI Generated Summary',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Copy summary',
                    onPressed: copySummary,
                    icon: const Icon(Icons.copy_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: primary.withAlpha(80)),
                  color: primary.withAlpha(10),
                ),
                child: SelectableText(
                  summary,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.7,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Generated by SkillPilot Academic Summarization V5.',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
