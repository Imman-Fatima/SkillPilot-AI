
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AIChatbotScreen extends StatefulWidget {
  final Future<void> Function()? onLogout;

  const AIChatbotScreen({
    super.key,
    this.onLogout,
  });

  @override
  State<AIChatbotScreen> createState() => _AIChatbotScreenState();
}

class _AIChatbotScreenState extends State<AIChatbotScreen> {
  final TextEditingController messageController = TextEditingController();
  final ScrollController scrollController = ScrollController();

  static const String historyKey = 'cortex_chat_history_v1';
  static const String darkKey = 'cortex_dark_mode';
  static const String languageKey = 'cortex_language';
  static const String notificationKey = 'cortex_notifications';

  List<Map<String, dynamic>> conversations = [];
  List<Map<String, dynamic>> messages = [];

  String? currentChatId;
  bool darkMode = false;
  bool notificationsEnabled = true;
  String language = 'English';
  bool isLoading = true;

  Color get background =>
      darkMode ? const Color(0xFF101827) : const Color(0xFFF5F7FB);

  Color get surface =>
      darkMode ? const Color(0xFF1C293B) : Colors.white;

  Color get textColor =>
      darkMode ? Colors.white : const Color(0xFF111C33);

  Color get mutedColor =>
      darkMode ? const Color(0xFFB0BDD0) : const Color(0xFF64748B);

  static const Color navy = Color(0xFF0B1F44);
  static const Color primary = Color(0xFF1D4E9E);

  bool get isUrdu => language == 'Urdu';

  String get welcomeTitle =>
      isUrdu ? 'Assalam-o-Alaikum! 👋' : 'Hello, Learner! 👋';

  String get welcomeDescription => isUrdu
      ? 'Main Cortex hoon, aapka personal learning assistant. Aaj kya seekhna chahenge?'
      : "I'm Cortex, your personal learning assistant. What would you like to explore today?";

  String get inputHint =>
      isUrdu ? 'Cortex se kuch poochein...' : 'Ask Cortex anything...';

  String get suggestionsTitle =>
      isUrdu ? 'MAIN AAP KI KAISE MADAD KAROON?' : 'HOW CAN I HELP YOU?';

  final List<String> suggestions = [
    'Help me learn something new',
    'Explain a difficult topic',
    'Give me study tips',
    'How can I improve my skills?',
  ];

  @override
  void initState() {
    super.initState();
    loadSavedData();
  }

  Future<void> loadSavedData() async {
    final prefs = await SharedPreferences.getInstance();

    final savedHistory = prefs.getString(historyKey);

    final List<Map<String, dynamic>> savedConversations =
    savedHistory == null
        ? <Map<String, dynamic>>[]
        : (jsonDecode(savedHistory) as List)
        .map<Map<String, dynamic>>(
          (item) => Map<String, dynamic>.from(item as Map),
    )
        .toList();

    if (!mounted) return;

    setState(() {
      conversations = savedConversations;
      darkMode = prefs.getBool(darkKey) ?? false;
      language = prefs.getString(languageKey) ?? 'English';
      notificationsEnabled = prefs.getBool(notificationKey) ?? true;
      isLoading = false;
    });
  }

  Future<void> saveHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(historyKey, jsonEncode(conversations));
  }

  Future<void> saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(darkKey, darkMode);
    await prefs.setString(languageKey, language);
    await prefs.setBool(notificationKey, notificationsEnabled);
  }

  void startNewChat() {
    setState(() {
      messages = [];
      currentChatId = null;
    });
  }

  Future<void> sendMessage([String? selectedText]) async {
    final message = (selectedText ?? messageController.text).trim();
    if (message.isEmpty) return;

    setState(() {
      currentChatId ??=
          DateTime.now().microsecondsSinceEpoch.toString();

      messages.add({
        'text': message,
        'isUser': true,
      });

      messages.add({
        'text': isUrdu
            ? 'Shukriya! Cortex AI ki real integration kal hogi. Filhal yeh demo response hai.'
            : 'Thanks for your question! Cortex AI will provide personalized learning guidance here once AI integration is connected.',
        'isUser': false,
      });
    });

    messageController.clear();
    await saveCurrentConversation();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> saveCurrentConversation() async {
    if (messages.isEmpty || currentChatId == null) return;

    final existingIndex = conversations.indexWhere(
          (chat) => chat['id'] == currentChatId,
    );

    final firstMessage = messages.firstWhere(
          (message) => message['isUser'] == true,
      orElse: () => {'text': 'New Chat'},
    );

    final firstText = firstMessage['text'] as String;

    final title = firstText.length > 35
        ? '${firstText.substring(0, 35)}...'
        : firstText;

    final conversation = {
      'id': currentChatId,
      'title': title,
      'messages': messages,
      'date': DateTime.now().toIso8601String(),
    };

    setState(() {
      if (existingIndex >= 0) {
        conversations[existingIndex] = conversation;
      } else {
        conversations.insert(0, conversation);
      }
    });

    await saveHistory();
  }

  void openConversation(Map<String, dynamic> chat) {
    setState(() {
      currentChatId = chat['id'] as String;
      messages = (chat['messages'] as List)
          .map<Map<String, dynamic>>(
            (item) => Map<String, dynamic>.from(item as Map),
      )
          .toList();
    });

    Navigator.pop(context);
  }

  Future<void> deleteConversation(String id) async {
    setState(() {
      conversations.removeWhere((chat) => chat['id'] == id);

      if (currentChatId == id) {
        messages = [];
        currentChatId = null;
      }
    });

    await saveHistory();
  }

  Future<void> clearAllHistory() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: surface,
        title: Text('Clear all history?', style: TextStyle(color: textColor)),
        content: Text(
          'This will permanently delete all saved conversations.',
          style: TextStyle(color: mutedColor),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Delete All',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() {
      conversations.clear();
      messages.clear();
      currentChatId = null;
    });

    await saveHistory();
  }

  void showHistory() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, sheetSetState) {
            return SizedBox(
              height: MediaQuery.of(context).size.height * 0.72,
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    height: 4,
                    width: 42,
                    decoration: BoxDecoration(
                      color: mutedColor.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 12, 14),
                    child: Row(
                      children: [
                        Icon(Icons.history_rounded, color: primary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Chat History',
                            style: TextStyle(
                              color: textColor,
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        if (conversations.isNotEmpty)
                          TextButton(
                            onPressed: () async {
                              Navigator.pop(sheetContext);
                              await clearAllHistory();
                            },
                            child: const Text(
                              'Clear All',
                              style: TextStyle(color: Colors.red),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Divider(color: mutedColor.withValues(alpha: 0.2)),
                  Expanded(
                    child: conversations.isEmpty
                        ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 48,
                            color: mutedColor,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No saved conversations yet',
                            style: TextStyle(color: mutedColor),
                          ),
                        ],
                      ),
                    )
                        : ListView.builder(
                      padding: const EdgeInsets.all(14),
                      itemCount: conversations.length,
                      itemBuilder: (context, index) {
                        final chat = conversations[index];

                        return Card(
                          color: background,
                          elevation: 0,
                          margin: const EdgeInsets.only(bottom: 9),
                          child: ListTile(
                            leading: const CircleAvatar(
                              backgroundColor: Color(0xFFE4ECF9),
                              child: Icon(
                                Icons.chat_rounded,
                                color: primary,
                              ),
                            ),
                            title: Text(
                              chat['title'] ?? 'Conversation',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: textColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              chat['date']?.toString().substring(0, 10) ?? '',
                              style: TextStyle(color: mutedColor),
                            ),
                            onTap: () => openConversation(chat),
                            trailing: IconButton(
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                color: Colors.red,
                              ),
                              onPressed: () async {
                                await deleteConversation(
                                  chat['id'] as String,
                                );
                                sheetSetState(() {});
                              },
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(sheetContext);
                          startNewChat();
                        },
                        icon: const Icon(Icons.add),
                        label: const Text('Start New Chat'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.all(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void showAccount() {
    final user = FirebaseAuth.instance.currentUser;

    showModalBottomSheet(
      context: context,
      backgroundColor: surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircleAvatar(
                radius: 35,
                backgroundColor: Color(0xFFE4ECF9),
                child: Icon(
                  Icons.person_rounded,
                  size: 38,
                  color: primary,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                user?.displayName ?? 'Learner',
                style: TextStyle(
                  color: textColor,
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                user?.email ?? 'No email available',
                style: TextStyle(color: mutedColor, fontSize: 13),
              ),
              const SizedBox(height: 22),
              ListTile(
                leading: const Icon(
                  Icons.verified_user_outlined,
                  color: primary,
                ),
                title: Text(
                  'Email Verification',
                  style: TextStyle(color: textColor),
                ),
                subtitle: Text(
                  user?.emailVerified == true ? 'Verified' : 'Not verified',
                  style: TextStyle(color: mutedColor),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    Navigator.pop(sheetContext);
                    await confirmLogout();
                  },
                  icon: const Icon(Icons.logout_rounded, color: Colors.red),
                  label: const Text(
                    'Logout',
                    style: TextStyle(color: Colors.red),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.all(14),
                    side: const BorderSide(color: Colors.red),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: surface,
        title: Text('Logout?', style: TextStyle(color: textColor)),
        content: Text(
          'Are you sure you want to logout from SkillPilot AI?',
          style: TextStyle(color: mutedColor),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Logout',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    if (widget.onLogout != null) {
      await widget.onLogout!();
    } else {
      await FirebaseAuth.instance.signOut();

      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    }
  }

  void showSettings() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, sheetSetState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 30),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Cortex Settings',
                    style: TextStyle(
                      color: textColor,
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 22),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: Icon(
                      darkMode
                          ? Icons.dark_mode_rounded
                          : Icons.light_mode_rounded,
                      color: primary,
                    ),
                    title: Text('Dark Mode', style: TextStyle(color: textColor)),
                    value: darkMode,
                    onChanged: (value) async {
                      setState(() => darkMode = value);
                      sheetSetState(() {});
                      await saveSettings();
                    },
                  ),
                  Divider(color: mutedColor.withValues(alpha: 0.2)),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.language_rounded,
                      color: primary,
                    ),
                    title: Text('Language', style: TextStyle(color: textColor)),
                    trailing: DropdownButton<String>(
                      value: language,
                      dropdownColor: surface,
                      style: TextStyle(color: textColor),
                      items: const [
                        DropdownMenuItem(value: 'English', child: Text('English')),
                        DropdownMenuItem(value: 'Urdu', child: Text('Urdu')),
                      ],
                      onChanged: (value) async {
                        if (value == null) return;
                        setState(() => language = value);
                        sheetSetState(() {});
                        await saveSettings();
                      },
                    ),
                  ),
                  Divider(color: mutedColor.withValues(alpha: 0.2)),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: const Icon(
                      Icons.notifications_outlined,
                      color: primary,
                    ),
                    title: Text(
                      'Notifications Preference',
                      style: TextStyle(color: textColor),
                    ),
                    value: notificationsEnabled,
                    onChanged: (value) async {
                      setState(() => notificationsEnabled = value);
                      sheetSetState(() {});
                      await saveSettings();
                    },
                  ),
                  Divider(color: mutedColor.withValues(alpha: 0.2)),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.info_outline_rounded,
                      color: primary,
                    ),
                    title: Text('About Cortex AI', style: TextStyle(color: textColor)),
                    subtitle: Text(
                      'Your personal learning assistant',
                      style: TextStyle(color: mutedColor),
                    ),
                    onTap: () {
                      showAboutDialog(
                        context: context,
                        applicationName: 'Cortex AI',
                        applicationVersion: '1.0.0',
                        applicationLegalese: 'Study by Cortex',
                      );
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  void dispose() {
    messageController.dispose();
    scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: surface,
        foregroundColor: textColor,
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              height: 42,
              width: 42,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [navy, primary]),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: Colors.white,
                size: 23,
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cortex AI',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: textColor,
                  ),
                ),
                Text(
                  'Your Learning Assistant',
                  style: TextStyle(fontSize: 11, color: mutedColor),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: startNewChat,
            tooltip: 'New Chat',
            icon: const Icon(Icons.add_comment_outlined),
          ),
          IconButton(
            onPressed: showHistory,
            tooltip: 'Chat History',
            icon: const Icon(Icons.history_rounded),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (value) {
              if (value == 'settings') showSettings();
              if (value == 'account') showAccount();
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'settings',
                child: Row(
                  children: [
                    Icon(Icons.settings_outlined),
                    SizedBox(width: 10),
                    Text('Settings'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'account',
                child: Row(
                  children: [
                    Icon(Icons.person_outline_rounded),
                    SizedBox(width: 10),
                    Text('Account & Logout'),
                  ],
                ),
              ),
            ],
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            color: mutedColor.withValues(alpha: 0.15),
            height: 1,
          ),
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          Expanded(
            child: messages.isEmpty
                ? ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const SizedBox(height: 20),
                Center(
                  child: Container(
                    height: 82,
                    width: 82,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [navy, primary],
                      ),
                      borderRadius: BorderRadius.circular(27),
                      boxShadow: [
                        BoxShadow(
                          color: primary.withValues(alpha: 0.22),
                          blurRadius: 22,
                          offset: const Offset(0, 9),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.psychology_alt_rounded,
                      color: Colors.white,
                      size: 43,
                    ),
                  ),
                ),
                const SizedBox(height: 23),
                Center(
                  child: Text(
                    welcomeTitle,
                    style: TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w900,
                      color: textColor,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  welcomeDescription,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.6,
                    color: mutedColor,
                  ),
                ),
                const SizedBox(height: 35),
                Text(
                  suggestionsTitle,
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w900,
                    color: mutedColor,
                  ),
                ),
                const SizedBox(height: 15),
                ...suggestions.map((suggestion) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 11),
                    child: Material(
                      color: surface,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => sendMessage(suggestion),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.auto_awesome_rounded,
                                color: primary,
                                size: 19,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  suggestion,
                                  style: TextStyle(
                                    color: textColor,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.arrow_forward_ios_rounded,
                                size: 14,
                                color: Color(0xFF94A3B8),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            )
                : ListView.builder(
              controller: scrollController,
              padding: const EdgeInsets.all(20),
              itemCount: messages.length,
              itemBuilder: (context, index) {
                final message = messages[index];
                final isUser = message['isUser'] as bool;

                return Align(
                  alignment: isUser
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    constraints: BoxConstraints(
                      maxWidth:
                      MediaQuery.of(context).size.width * 0.78,
                    ),
                    margin: const EdgeInsets.only(bottom: 15),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      color: isUser ? primary : surface,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(18),
                        topRight: const Radius.circular(18),
                        bottomLeft: Radius.circular(isUser ? 18 : 5),
                        bottomRight: Radius.circular(isUser ? 5 : 18),
                      ),
                    ),
                    child: Text(
                      message['text'] as String,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.5,
                        color: isUser ? Colors.white : textColor,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 13, 16, 18),
            decoration: BoxDecoration(
              color: surface,
              border: Border(
                top: BorderSide(
                  color: mutedColor.withValues(alpha: 0.15),
                ),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: messageController,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => sendMessage(),
                      style: TextStyle(color: textColor),
                      decoration: InputDecoration(
                        hintText: inputHint,
                        hintStyle: TextStyle(
                          color: mutedColor,
                          fontSize: 13,
                        ),
                        filled: true,
                        fillColor: background,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 17,
                          vertical: 14,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(17),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Container(
                    height: 49,
                    width: 49,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [navy, primary],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: IconButton(
                      onPressed: () => sendMessage(),
                      icon: const Icon(
                        Icons.send_rounded,
                        color: Colors.white,
                        size: 21,
                      ),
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
