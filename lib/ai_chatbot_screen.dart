
import 'dart:convert';
import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'app_stats.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

const Color cortexPrimary = Color(0xFF7A66C2);
const Color cortexNavy = Color(0xFF2E2A55);

class AIChatbotScreen extends StatefulWidget {
  final Future<void> Function()? onLogout;

  const AIChatbotScreen({super.key, this.onLogout});

  @override
  State<AIChatbotScreen> createState() => _AIChatbotScreenState();
}

class _AIChatbotScreenState extends State<AIChatbotScreen> {
  final TextEditingController messageController = TextEditingController();
  final ScrollController scrollController = ScrollController();

  final GenerativeModel model = FirebaseAI.googleAI().generativeModel(
    model: 'gemini-3.5-flash-lite',
  );

  static const String historyKey = 'cortex_chat_history_v1';
  static const String darkKey = 'cortex_dark_mode';
  static const String languageKey = 'cortex_language';
  static const String responseKey = 'cortex_response_style';
  static const String autoReadKey = 'cortex_auto_read';
  static const String textKey = 'cortex_text_scale';

  final FlutterTts tts = FlutterTts();
  final SpeechToText speech = SpeechToText();
  bool isListening = false;

  Future<void> speak(String text) async {
    await tts.stop();
    await tts.setLanguage('en-US');
    await tts.speak(text);
  }

  Future<void> toggleMic() async {
    if (isListening) {
      await speech.stop();
      if (mounted) setState(() => isListening = false);
      return;
    }
    final ready = await speech.initialize(
      onStatus: (status) {
        if (mounted) setState(() => isListening = status == 'listening');
      },
      onError: (_) {
        if (mounted) setState(() => isListening = false);
      },
    );
    if (!mounted) return;
    if (!ready) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please allow microphone access.')),
      );
      return;
    }
    setState(() => isListening = true);
    await speech.listen(
      onResult: (result) {
        if (mounted) messageController.text = result.recognizedWords;
      },
    );
  }

  List<Map<String, dynamic>> conversations = [];
  List<Map<String, dynamic>> messages = [];

  String? currentChatId;
  String language = 'English';

  bool darkMode = false;
  String responseStyle = 'Balanced';
  bool autoRead = false;
  double textScale = 1.0;
  bool isSending = false;
  bool isLoading = true;

  Color get background =>
      darkMode
          ? const Color(0xFF17162B)
          : const Color(0xFFE7E5F0);

  Color get surface =>
      darkMode ? const Color(0xFF211F3D) : const Color(0xFFEFEDF7);

  Color get textColor =>
      darkMode ? Colors.white : const Color(0xFF2E2A55);

  Color get mutedColor =>
      darkMode ? const Color(0xFFB0BCD0) : const Color(0xFF64748B);

  bool get isUrdu => language == 'Urdu';

  @override
  void initState() {
    super.initState();
    loadSavedData();
  }

  Future<void> loadSavedData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedHistory = prefs.getString(historyKey);

      if (savedHistory != null) {
        final decoded = jsonDecode(savedHistory) as List;
        conversations = decoded
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      }

      darkMode = isDarkMode;
      language = prefs.getString(languageKey) ?? 'English';
      responseStyle = prefs.getString(responseKey) ?? 'Balanced';
      autoRead = prefs.getBool(autoReadKey) ?? false;
      textScale = prefs.getDouble(textKey) ?? 1.0;
    } catch (e) {
      debugPrint('Loading chatbot data failed: $e');
    }

    if (!mounted) return;

    setState(() => isLoading = false);
  }

  Future<void> saveHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(historyKey, jsonEncode(conversations));
  }

  Future<void> saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(darkKey, darkMode);
    await prefs.setString(languageKey, language);
    await prefs.setString(responseKey, responseStyle);
    await prefs.setBool(autoReadKey, autoRead);
    await prefs.setDouble(textKey, textScale);
  }

  void startNewChat() {
    setState(() {
      messages = [];
      currentChatId = null;
    });
  }

  String detectCategory(String question) {
    final q = question.toLowerCase();

    if (['cook', 'recipe', 'food', 'bake', 'kitchen']
        .any(q.contains)) {
      return 'Cooking';
    }

    if (['garden', 'plant', 'flower', 'soil', 'seed']
        .any(q.contains)) {
      return 'Gardening';
    }

    if (['craft', 'paint', 'draw', 'art', 'design']
        .any(q.contains)) {
      return 'Art and Craft';
    }

    if (['laboratory', 'lab', 'experiment', 'chemical', 'microscope']
        .any(q.contains)) {
      return 'Laboratory Skills';
    }

    if (['study', 'exam', 'assignment', 'programming', 'computer',
      'code', 'math'].any(q.contains)) {
      return 'Study and Academics';
    }

    return 'General Learning';
  }

  Future<void> sendMessage([String? selectedText]) async {
    final message = (selectedText ?? messageController.text).trim();

    if (message.isEmpty || isSending) return;

    final previousMessages =
    List<Map<String, dynamic>>.from(messages);

    setState(() {
      isSending = true;
      currentChatId ??=
          DateTime
              .now()
              .millisecondsSinceEpoch
              .toString();

      messages.add({
        'text': message,
        'isUser': true,
      });
    });

    messageController.clear();
    scrollToBottom();

    try {
      final history = previousMessages.map((item) {
        final text = item['text'] as String;

        if (item['isUser'] == true) {
          return Content.text(text);
        }

        return Content.model([TextPart(text)]);
      }).toList();

      final chat = model.startChat(history: history);

      final languageInstruction = isUrdu
          ? 'Reply in simple Roman Urdu using English letters. Do not use Urdu script.'
          : 'Reply in simple, clear English.';

      final category = detectCategory(message);

      final styleInstruction = responseStyle == 'Short'
          ? 'Keep the answer very short: at most 4 lines.'
          : responseStyle == 'Detailed'
          ? 'Give a detailed answer with steps and examples.'
          : 'Give a clear answer of moderate length.';

      final prompt = '''
You are Cortex, the personal AI learning assistant inside SkillPilot AI.

Help users learn:
1. Cooking
2. Gardening
3. Art and Craft
4. Laboratory Skills
5. Study and Academics

Current question category: $category

Instructions:
- Give accurate and educational answers.
- Explain difficult concepts step by step.
- Reply in plain text with short numbered steps, without markdown symbols.
- Give practical examples.
- Keep answers clear and easy to understand.
- Remember previous messages and maintain conversation context.
- Do not repeat information unnecessarily.
- Include relevant safety precautions for cooking and laboratory topics.
- Never invent facts or claim to have performed experiments.
- Ask for clarification if the question is unclear.

$languageInstruction
$styleInstruction

User question: $message
''';

      final response = await chat.sendMessage(Content.text(prompt));
      final answer = response.text?.trim();
      if (autoRead && answer != null && answer.isNotEmpty) speak(answer);
      recordActivity();

      if (!mounted) return;

      setState(() {
        messages.add({
          'text': (answer == null || answer.isEmpty)
              ? 'Sorry, I could not generate a response. Please try again.'
              : answer,
          'isUser': false,
          'helpful': false,
        });
      });
    } catch (e, stackTrace) {
      debugPrint('========== CORTEX AI ERROR ==========');
      debugPrint('ERROR: $e');
      debugPrint('STACK TRACE: $stackTrace');
      debugPrint('=====================================');

      if (!mounted) return;

      setState(() {
        messages.add({
          'text': 'Cortex AI connection failed. Please try again.',
          'isUser': false,
          'helpful': false,
        });
      });
    } finally {
      if (mounted) {
        setState(() => isSending = false);
        await saveCurrentConversation();
        scrollToBottom();
      }
    }
  }

  Future<void> saveCurrentConversation() async {
    if (messages.isEmpty || currentChatId == null) return;

    final firstMessage = messages.firstWhere(
          (item) => item['isUser'] == true,
      orElse: () => {'text': 'New Chat'},
    );

    String title = firstMessage['text'] ?? 'New Chat';

    if (title.length > 35) {
      title = '${title.substring(0, 35)}...';
    }

    final index = conversations.indexWhere(
          (item) => item['id'] == currentChatId,
    );

    final conversation = {
      'id': currentChatId,
      'title': title,
      'messages': messages,
      'date': DateTime.now().toIso8601String(),
    };

    if (index >= 0) {
      conversations[index] = conversation;
    } else {
      conversations.insert(0, conversation);
    }

    await saveHistory();
  }

  void openConversation(Map<String, dynamic> conversation) {
    setState(() {
      currentChatId = conversation['id'];
      messages = (conversation['messages'] as List)
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    });

    scrollToBottom();
  }

  Future<void> deleteConversation(String id) async {
    setState(() {
      conversations.removeWhere((item) => item['id'] == id);

      if (currentChatId == id) {
        messages = [];
        currentChatId = null;
      }
    });

    await saveHistory();
  }

  Future<void> clearAllHistory() async {
    setState(() {
      conversations.clear();
      messages.clear();
      currentChatId = null;
    });

    await saveHistory();
  }

  Future<void> copyAnswer(String text) async {
    await Clipboard.setData(ClipboardData(text: text));

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Answer copied!'),
        backgroundColor: cortexPrimary,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> toggleHelpful(int index) async {
    setState(() {
      messages[index]['helpful'] =
      !(messages[index]['helpful'] == true);
    });

    await saveCurrentConversation();
  }

  void scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !scrollController.hasClients) return;

      scrollController.animateTo(
        scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> openHistoryPage() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            CortexHistoryPage(
              conversations: conversations,
              darkMode: darkMode,
              onOpen: (conversation) {
                openConversation(conversation);
                Navigator.pop(context);
              },
              onDelete: deleteConversation,
              onClearAll: clearAllHistory,
              onRename: renameConversation,
              onNewChat: () {
                startNewChat();
                Navigator.pop(context);
              },
            ),
      ),
    );

    if (mounted) setState(() {});
  }

  Future<void> openSettingsPage() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            CortexSettingsPage(
              darkMode: darkMode,
              language: language,
              responseStyle: responseStyle,
              autoRead: autoRead,
              textScale: textScale,
              onDarkModeChanged: (value) async {
                setState(() => darkMode = value);
                await setDarkMode(value);
              },
              onLanguageChanged: (value) async {
                setState(() => language = value);
                await saveSettings();
              },
              onResponseStyleChanged: (value) async {
                setState(() => responseStyle = value);
                await saveSettings();
              },
              onAutoReadChanged: (value) async {
                setState(() => autoRead = value);
                await saveSettings();
              },
              onTextScaleChanged: (value) async {
                setState(() => textScale = value);
                await saveSettings();
              },
              onClearHistory: clearAllHistory,
            ),
      ),
    );

    if (mounted) setState(() {});
  }

  Future<void> openAccountPage() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            CortexAccountPage(
              onLogout: confirmLogout,
            ),
      ),
    );
  }

  Future<void> confirmLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) =>
          AlertDialog(
            backgroundColor: surface,
            title: Text('Logout', style: TextStyle(color: textColor)),
            content: Text(
              'Are you sure you want to logout?',
              style: TextStyle(color: mutedColor),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: cortexPrimary,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Logout'),
              ),
            ],
          ),
    );

    if (confirm != true || !mounted) return;

    if (widget.onLogout != null) {
      await widget.onLogout!();
    } else {
      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  void showNote(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: cortexPrimary,
      ),
    );
  }

  PopupMenuItem<String> menuItem(String value, IconData icon, String label,
      {bool danger = false}) {
    final color = danger ? Colors.redAccent : textColor;
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        children: [
          Icon(icon, color: color, size: 21),
          const SizedBox(width: 12),
          Text(label,
              style: TextStyle(color: color, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Future<void> copyConversation() async {
    if (messages.isEmpty) {
      showNote('Nothing to copy yet.');
      return;
    }
    final text = messages
        .map((m) => '${m['isUser'] == true ? 'You' : 'Cortex'}: ${m['text']}')
        .join('\n\n');
    await Clipboard.setData(ClipboardData(text: text));
    showNote('Conversation copied');
  }

  Future<void> clearCurrentChat() async {
    if (messages.isEmpty) {
      showNote('This chat is already empty.');
      return;
    }
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: surface,
        title: Text('Clear this chat?', style: TextStyle(color: textColor)),
        content: Text('This conversation will be removed from history.',
            style: TextStyle(color: mutedColor)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Clear',
                style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    setState(() {
      conversations.removeWhere((item) => item['id'] == currentChatId);
      messages = [];
      currentChatId = null;
    });
    await saveHistory();
  }

  Future<void> renameConversation(String id, String title) async {
    final index = conversations.indexWhere((item) => item['id'] == id);
    if (index < 0) return;
    conversations[index]['title'] = title;
    await saveHistory();
  }

  Widget buildSuggestion(String text, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => sendMessage(text),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 15,
              vertical: 14,
            ),
            child: Row(
              children: [
                Icon(icon, color: cortexPrimary, size: 21),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    text,
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios,
                  size: 14,
                  color: mutedColor,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget buildWelcome() {
    final user = FirebaseAuth.instance.currentUser;
    final name = user?.displayName
        ?.split(' ')
        .first ?? 'Learner';

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              height: 85,
              width: 85,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [cortexNavy, cortexPrimary],
                ),
                borderRadius: BorderRadius.circular(27),
              ),
              child: const Icon(
                Icons.psychology_alt_rounded,
                color: Colors.white,
                size: 48,
              ),
            ),
            const SizedBox(height: 22),
            Text(
              isUrdu ? 'Assalam-o-Alaikum, $name!' : 'Hello, $name!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: textColor,
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 9),
            Text(
              isUrdu
                  ? 'Main Cortex hoon. Aaj kya seekhna chahtay hain?'
                  : 'I am Cortex. What would you like to learn today?',
              textAlign: TextAlign.center,
              style: TextStyle(color: mutedColor, fontSize: 14),
            ),
            const SizedBox(height: 28),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                isUrdu ? 'Aaj kya seekhna hai?' : 'Explore Learning',
                style: TextStyle(
                  color: textColor,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 14),
            buildSuggestion(
              'Help me learn something new',
              Icons.auto_awesome,
            ),
            buildSuggestion(
              'Explain a difficult topic',
              Icons.menu_book_rounded,
            ),
            buildSuggestion(
              'Give me study tips',
              Icons.school_rounded,
            ),
            buildSuggestion(
              'How can I improve my skills?',
              Icons.trending_up_rounded,
            ),
          ],
        ),
      ),
    );
  }

  Widget buildMessage(Map<String, dynamic> item, int index) {
    final isUser = item['isUser'] == true;
    final text = item['text'] ?? '';
    final helpful = item['helpful'] == true;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery
                .of(context)
                .size
                .width * 0.84,
          ),
          child: Column(
            crossAxisAlignment: isUser
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 13,
                ),
                decoration: BoxDecoration(
                  color: isUser ? cortexPrimary : surface,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(18),
                    topRight: const Radius.circular(18),
                    bottomLeft: Radius.circular(isUser ? 18 : 4),
                    bottomRight: Radius.circular(isUser ? 4 : 18),
                  ),
                  border: isUser
                      ? null
                      : Border.all(
                    color: darkMode
                        ? Colors.white10
                        : const Color(0xFFE2E8F0),
                  ),
                ),
                child: SelectableText(
                  text,
                  style: TextStyle(
                    color: isUser ? Colors.white : textColor,
                    fontSize: 14.5 * textScale,
                    height: 1.5,
                  ),
                ),
              ),
              if (!isUser)
                Padding(
                  padding: const EdgeInsets.only(left: 4, top: 3),
                  child: Wrap(
                    spacing: 2,
                    children: [
                      TextButton.icon(
                        onPressed: () => copyAnswer(text),
                        icon: Icon(
                          Icons.copy_rounded,
                          size: 15,
                          color: mutedColor,
                        ),
                        label: Text(
                          'Copy',
                          style: TextStyle(
                            color: mutedColor,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => speak(text),
                        icon: Icon(Icons.volume_up_rounded,
                            size: 15, color: mutedColor),
                        label: Text('Listen',
                            style:
                            TextStyle(color: mutedColor, fontSize: 12)),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          final q = index > 0
                              ? (messages[index - 1]['text'] ?? '').toString()
                              : 'Cortex answer';
                          final title =
                          q.length > 40 ? '${q.substring(0, 40)}...' : q;
                          await saveNoteFromText(
                              subject: 'Cortex AI',
                              title: title.isEmpty ? 'Cortex answer' : title,
                              content: text);
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Saved to Notes')),
                          );
                        },
                        icon: Icon(Icons.bookmark_add_outlined,
                            size: 15, color: mutedColor),
                        label: Text('Save',
                            style:
                            TextStyle(color: mutedColor, fontSize: 12)),
                      ),
                      TextButton.icon(
                        onPressed: () => toggleHelpful(index),
                        icon: Icon(
                          helpful
                              ? Icons.thumb_up
                              : Icons.thumb_up_outlined,
                          size: 15,
                          color: helpful ? cortexPrimary : mutedColor,
                        ),
                        label: Text(
                          helpful ? 'Helpful' : 'Helpful?',
                          style: TextStyle(
                            color: helpful ? cortexPrimary : mutedColor,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildTypingIndicator() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 13,
        ),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(17),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              height: 16,
              width: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: cortexPrimary,
              ),
            ),
            const SizedBox(width: 11),
            Text(
              'Cortex is thinking...',
              style: TextStyle(color: mutedColor, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildChatInput() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
      decoration: BoxDecoration(
        color: surface,
        border: Border(
          top: BorderSide(
            color: darkMode
                ? Colors.white10
                : const Color(0xFFE2E8F0),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            IconButton.filledTonal(
              tooltip: 'Voice input',
              onPressed: toggleMic,
              icon: Icon(isListening
                  ? Icons.stop_rounded
                  : Icons.mic_none_rounded),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: messageController,
                minLines: 1,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                style: TextStyle(color: textColor, fontSize: 14),
                decoration: InputDecoration(
                  hintText: isUrdu
                      ? 'Apna sawal likhein...'
                      : 'Ask Cortex anything...',
                  hintStyle: TextStyle(color: mutedColor, fontSize: 13),
                  filled: true,
                  fillColor: background,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 17,
                    vertical: 13,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(25),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(25),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(25),
                    borderSide: const BorderSide(color: cortexPrimary),
                  ),
                ),
                onSubmitted: (_) => sendMessage(),
              ),
            ),
            const SizedBox(width: 9),
            SizedBox(
              height: 48,
              width: 48,
              child: ElevatedButton(
                onPressed: isSending ? null : () => sendMessage(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: cortexPrimary,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Icon(Icons.send_rounded, size: 21),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    tts.stop();
    speech.stop();
    messageController.dispose();
    scrollController.dispose();
    super.dispose();
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: cortexNavy,
        foregroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 14,
        title: Row(
          children: [
            Container(
              height: 38,
              width: 38,
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(25),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.psychology_alt_rounded,
                color: Colors.white,
                size: 24,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Cortex AI',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Your Learning Assistant',
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: startNewChat,
            icon: const Icon(Icons.add_comment_outlined),
            tooltip: 'New Chat',
          ),
          IconButton(
            onPressed: openHistoryPage,
            icon: const Icon(Icons.history_rounded),
            tooltip: 'Chat History',
          ),
          PopupMenuButton<String>(
            color: surface,
            iconColor: Colors.white,
            tooltip: 'More',
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            onSelected: (value) {
              switch (value) {
                case 'copy':
                  copyConversation();
                  break;
                case 'clear':
                  clearCurrentChat();
                  break;
                case 'settings':
                  openSettingsPage();
                  break;
                case 'account':
                  openAccountPage();
                  break;
              }
            },
            itemBuilder: (context) => [
              menuItem('copy', Icons.copy_rounded, 'Copy conversation'),
              menuItem('clear', Icons.cleaning_services_outlined,
                  'Clear this chat',
                  danger: true),
              const PopupMenuDivider(),
              menuItem('settings', Icons.settings_outlined, 'Settings'),
              menuItem('account', Icons.person_outline, 'Account'),
            ],
          ),
        ],
      ),
      body: isLoading
          ? const Center(
        child: CircularProgressIndicator(
          color: cortexPrimary,
        ),
      )
          : Column(
        children: [
          Expanded(
            child: messages.isEmpty
                ? buildWelcome()
                : ListView.builder(
              controller: scrollController,
              padding: const EdgeInsets.symmetric(
                horizontal: 15,
                vertical: 15,
              ),
              itemCount:
              messages.length + (isSending ? 1 : 0),
              itemBuilder: (context, index) {
                if (index >= messages.length) {
                  return buildTypingIndicator();
                }

                return buildMessage(
                  messages[index],
                  index,
                );
              },
            ),
          ),
          buildChatInput(),
        ],
      ),
    );
  }
}
// --------------------------------------------------
// CHAT HISTORY PAGE
// --------------------------------------------------

class CortexHistoryPage extends StatefulWidget {
  final List<Map<String, dynamic>> conversations;
  final bool darkMode;
  final Function(Map<String, dynamic>) onOpen;
  final Future<void> Function(String) onDelete;
  final Future<void> Function() onClearAll;
  final VoidCallback onNewChat;
  final Future<void> Function(String, String) onRename;

  const CortexHistoryPage({
    super.key,
    required this.conversations,
    required this.darkMode,
    required this.onOpen,
    required this.onDelete,
    required this.onClearAll,
    required this.onNewChat,
    required this.onRename,
  });

  @override
  State<CortexHistoryPage> createState() => _CortexHistoryPageState();
}

class _CortexHistoryPageState extends State<CortexHistoryPage> {
  Color get background => widget.darkMode
      ? const Color(0xFF17162B)
      : const Color(0xFFE7E5F0);

  Color get surface => widget.darkMode
      ? const Color(0xFF211F3D)
      : Colors.white;

  Color get textColor =>
      widget.darkMode ? Colors.white : const Color(0xFF2E2A55);

  Color get mutedColor =>
      widget.darkMode ? const Color(0xFFB0BCD0) : const Color(0xFF64748B);

  Future<void> deleteItem(String id) async {
    await widget.onDelete(id);
    if (mounted) setState(() {});
  }

  PopupMenuItem<String> entry(String value, IconData icon, String label,
      {bool danger = false}) {
    final color = danger ? Colors.redAccent : textColor;
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        children: [
          Icon(icon, color: color, size: 21),
          const SizedBox(width: 12),
          Text(label,
              style: TextStyle(color: color, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Future<void> renameItem(Map<String, dynamic> item) async {
    final controller =
    TextEditingController(text: (item['title'] ?? '').toString());
    final title = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: surface,
        title: Text('Rename chat', style: TextStyle(color: textColor)),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 40,
          style: TextStyle(color: textColor),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (title == null || title.isEmpty) return;
    await widget.onRename(item['id'] as String, title);
    if (mounted) setState(() {});
  }

  Future<void> copyItem(Map<String, dynamic> item) async {
    final list = (item['messages'] as List?) ?? [];
    final text = list
        .map((m) => '${m['isUser'] == true ? 'You' : 'Cortex'}: ${m['text']}')
        .join('\n\n');
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Chat copied'),
        backgroundColor: cortexPrimary,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> clearHistory() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear all history?'),
        content: const Text(
          'This will delete all saved conversations.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await widget.onClearAll();
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: cortexNavy,
        foregroundColor: Colors.white,
        title: const Text('Chat History'),
        actions: [
          IconButton(
            onPressed: widget.onNewChat,
            icon: const Icon(Icons.add_comment_outlined),
            tooltip: 'New Chat',
          ),
          IconButton(
            onPressed: widget.conversations.isEmpty ? null : clearHistory,
            icon: const Icon(Icons.delete_sweep_outlined),
            tooltip: 'Clear All',
          ),
        ],
      ),
      body: widget.conversations.isEmpty
          ? Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.history_rounded,
              size: 60,
              color: mutedColor,
            ),
            const SizedBox(height: 14),
            Text(
              'No chat history yet',
              style: TextStyle(
                color: textColor,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              'Your conversations will appear here.',
              style: TextStyle(color: mutedColor),
            ),
          ],
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: widget.conversations.length,
        itemBuilder: (context, index) {
          final item = widget.conversations[index];
          final id = item['id'] as String;

          return Padding(
            padding: const EdgeInsets.only(bottom: 11),
            child: Material(
              color: surface,
              borderRadius: BorderRadius.circular(17),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 7,
                ),
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFDCD7F0),
                  child: Icon(
                    Icons.chat_bubble_outline,
                    color: cortexPrimary,
                  ),
                ),
                title: Text(
                  item['title'] ?? 'New Chat',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: textColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  item['date'] ?? '',
                  style: TextStyle(
                    color: mutedColor,
                    fontSize: 11,
                  ),
                ),
                onTap: () => widget.onOpen(item),
                trailing: PopupMenuButton<String>(
                  color: surface,
                  icon: Icon(Icons.more_vert_rounded, color: mutedColor),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  onSelected: (value) {
                    switch (value) {
                      case 'open':
                        widget.onOpen(item);
                        break;
                      case 'rename':
                        renameItem(item);
                        break;
                      case 'copy':
                        copyItem(item);
                        break;
                      case 'delete':
                        deleteItem(id);
                        break;
                    }
                  },
                  itemBuilder: (context) => [
                    entry('open', Icons.open_in_new_rounded, 'Open chat'),
                    entry('rename', Icons.edit_outlined, 'Rename'),
                    entry('copy', Icons.copy_rounded, 'Copy chat'),
                    const PopupMenuDivider(),
                    entry('delete', Icons.delete_outline, 'Delete',
                        danger: true),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// --------------------------------------------------
// SETTINGS PAGE
// --------------------------------------------------

class CortexSettingsPage extends StatefulWidget {
  final bool darkMode;
  final String language;
  final String responseStyle;
  final bool autoRead;
  final double textScale;

  final ValueChanged<bool> onDarkModeChanged;
  final ValueChanged<String> onLanguageChanged;
  final ValueChanged<String> onResponseStyleChanged;
  final ValueChanged<bool> onAutoReadChanged;
  final ValueChanged<double> onTextScaleChanged;
  final Future<void> Function() onClearHistory;

  const CortexSettingsPage({
    super.key,
    required this.darkMode,
    required this.language,
    required this.responseStyle,
    required this.autoRead,
    required this.textScale,
    required this.onDarkModeChanged,
    required this.onLanguageChanged,
    required this.onResponseStyleChanged,
    required this.onAutoReadChanged,
    required this.onTextScaleChanged,
    required this.onClearHistory,
  });

  @override
  State<CortexSettingsPage> createState() => _CortexSettingsPageState();
}

class _CortexSettingsPageState extends State<CortexSettingsPage> {
  late bool darkMode;
  late bool autoRead;
  late String language;
  late String responseStyle;
  late double textScale;

  @override
  void initState() {
    super.initState();
    darkMode = widget.darkMode;
    language = widget.language;
    responseStyle = widget.responseStyle;
    autoRead = widget.autoRead;
    textScale = widget.textScale;
  }

  Color get background =>
      darkMode ? const Color(0xFF17162B) : const Color(0xFFE7E5F0);

  Color get surface => darkMode ? const Color(0xFF211F3D) : const Color(0xFFEFEDF7);

  Color get textColor =>
      darkMode ? Colors.white : const Color(0xFF2E2A55);

  Color get mutedColor =>
      darkMode ? const Color(0xFFB0BCD0) : const Color(0xFF64748B);

  Widget heading(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      child: Text(
        title,
        style: TextStyle(
          color: mutedColor,
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget card({required Widget child}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: child,
    );
  }

  Widget titleRow(IconData icon, String title, {Widget? trailing}) {
    return Row(
      children: [
        Icon(icon, color: cortexPrimary),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: textColor,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
        ),
        if (trailing != null) trailing,
      ],
    );
  }

  Widget segments(List<String> values, String selected,
      ValueChanged<String> onChanged,
      {Map<String, String>? labels}) {
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<String>(
        showSelectedIcon: false,
        segments: [
          for (final v in values)
            ButtonSegment(value: v, label: Text(labels?[v] ?? v)),
        ],
        selected: {selected},
        onSelectionChanged: (s) => onChanged(s.first),
      ),
    );
  }

  Future<void> confirmClear() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: surface,
        title: Text('Delete all chats?', style: TextStyle(color: textColor)),
        content: Text('Your Cortex chat history will be removed.',
            style: TextStyle(color: mutedColor)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete',
                style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await widget.onClearHistory();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Chat history deleted'),
        backgroundColor: cortexPrimary,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: cortexNavy,
        foregroundColor: Colors.white,
        title: const Text('Cortex Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          heading('APPEARANCE'),
          card(
            child: titleRow(
              Icons.dark_mode_outlined,
              'Dark mode',
              trailing: Switch(
                value: darkMode,
                activeThumbColor: cortexPrimary,
                onChanged: (value) {
                  setState(() => darkMode = value);
                  widget.onDarkModeChanged(value);
                },
              ),
            ),
          ),
          card(
            child: Column(
              children: [
                titleRow(
                  Icons.format_size_rounded,
                  'Text size',
                  trailing: Text(
                    '${(textScale * 100).round()}%',
                    style: TextStyle(color: mutedColor),
                  ),
                ),
                Slider(
                  value: textScale,
                  min: 0.85,
                  max: 1.4,
                  divisions: 11,
                  activeColor: cortexPrimary,
                  onChanged: (value) {
                    setState(() => textScale = value);
                    widget.onTextScaleChanged(value);
                  },
                ),
              ],
            ),
          ),
          heading('CORTEX AI'),
          card(
            child: Column(
              children: [
                titleRow(Icons.language_rounded, 'Reply language'),
                const SizedBox(height: 12),
                segments(
                  const ['English', 'Urdu'],
                  language,
                      (value) {
                    setState(() => language = value);
                    widget.onLanguageChanged(value);
                  },
                  labels: const {'Urdu': 'Roman Urdu'},
                ),
              ],
            ),
          ),
          card(
            child: Column(
              children: [
                titleRow(Icons.tune_rounded, 'Answer length'),
                const SizedBox(height: 12),
                segments(
                  const ['Short', 'Balanced', 'Detailed'],
                  responseStyle,
                      (value) {
                    setState(() => responseStyle = value);
                    widget.onResponseStyleChanged(value);
                  },
                ),
              ],
            ),
          ),
          card(
            child: titleRow(
              Icons.volume_up_rounded,
              'Read answers aloud',
              trailing: Switch(
                value: autoRead,
                activeThumbColor: cortexPrimary,
                onChanged: (value) {
                  setState(() => autoRead = value);
                  widget.onAutoReadChanged(value);
                },
              ),
            ),
          ),
          heading('DATA'),
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(18),
            ),
            child: ListTile(
              onTap: confirmClear,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              leading:
              const Icon(Icons.delete_sweep_outlined, color: Colors.redAccent),
              title: const Text(
                'Delete all chats',
                style: TextStyle(
                  color: Colors.redAccent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          heading('ABOUT'),
          card(
            child: Column(
              children: [
                const SizedBox(height: 6),
                const Icon(Icons.psychology_alt_rounded,
                    color: cortexPrimary, size: 40),
                const SizedBox(height: 8),
                Text(
                  'Cortex AI',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Powered by Gemini AI  •  v1.0.0',
                  style: TextStyle(
                    color: cortexPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------
// ACCOUNT PAGE
// --------------------------------------------------

class CortexAccountPage extends StatelessWidget {
  final Future<void> Function() onLogout;

  const CortexAccountPage({
    super.key,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final name = user?.displayName ?? 'Learner';
    final email = user?.email ?? 'No email available';
    final verified = user?.emailVerified ?? false;

    return Scaffold(
      backgroundColor: const Color(0xFFE7E5F0),
      appBar: AppBar(
        backgroundColor: cortexNavy,
        foregroundColor: Colors.white,
        title: const Text('My Account'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 30,
            ),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [cortexNavy, cortexPrimary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 42,
                  backgroundColor: Colors.white.withAlpha(35),
                  child: const Icon(
                    Icons.person_rounded,
                    color: Colors.white,
                    size: 48,
                  ),
                ),
                const SizedBox(height: 15),
                Text(
                  name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  email,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(30),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        verified ? Icons.verified : Icons.warning_amber,
                        color: Colors.white,
                        size: 17,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        verified ? 'Email Verified' : 'Email Not Verified',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 25),
          const Text(
            'Account Information',
            style: TextStyle(
              color: Color(0xFF2E2A55),
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 13),
          Card(
            color: Colors.white,
            elevation: 0,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.person_outline,
                    color: cortexPrimary,
                  ),
                  title: const Text('Full Name'),
                  subtitle: Text(name),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.email_outlined,
                    color: cortexPrimary,
                  ),
                  title: const Text('Email Address'),
                  subtitle: Text(email),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.security_outlined,
                    color: cortexPrimary,
                  ),
                  title: const Text('Verification Status'),
                  subtitle: Text(
                    verified ? 'Verified' : 'Not Verified',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 25),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onLogout,
              icon: const Icon(Icons.logout),
              label: const Text('Logout'),
              style: ElevatedButton.styleFrom(
                backgroundColor: cortexPrimary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
,