import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_stats.dart';
import 'app_theme.dart';
import 'skill_data.dart';
import 'tools_common.dart';

String formatAmount(double value) {
  final rounded = (value * 100).round() / 100;
  if (rounded == rounded.roundToDouble()) return rounded.toInt().toString();
  var text = rounded.toStringAsFixed(2);
  while (text.endsWith('0')) {
    text = text.substring(0, text.length - 1);
  }
  return text;
}

String ingredientText(Ingredient i, double scale) {
  final amount = formatAmount(i.amount * scale);
  final unit = i.unit.isEmpty ? '' : ' ${i.unit}';
  return '$amount$unit ${i.name}';
}

// ---------------------------------------------------------------------
// RECIPES
// ---------------------------------------------------------------------
class RecipesScreen extends StatefulWidget {
  const RecipesScreen({super.key});

  @override
  State<RecipesScreen> createState() => _RecipesScreenState();
}

class _RecipesScreenState extends State<RecipesScreen> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final list = recipes
        .where((r) => r.title.toLowerCase().contains(query.toLowerCase()))
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recipes'),
        actions: [
          IconButton(
            tooltip: 'Shopping list',
            icon: const Icon(Icons.shopping_cart_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ShoppingListScreen()),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            onChanged: (v) => setState(() => query = v.trim()),
            style: TextStyle(color: cText),
            decoration: toolInput('Search recipes').copyWith(
              prefixIcon: const Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: 16),
          if (list.isEmpty)
            emptyState(Icons.search_off_rounded, 'No recipe found')
          else
            for (final r in list)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: softCard(18),
                child: Material(
                  type: MaterialType.transparency,
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18)),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => RecipeDetailScreen(recipe: r)),
                    ),
                    leading: Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: cSoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.restaurant_rounded,
                          color: kTeal, size: 22),
                    ),
                    title: Text(r.title,
                        style: TextStyle(
                            color: cText, fontWeight: FontWeight.w800)),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Wrap(
                        spacing: 8,
                        children: [
                          infoChip('${r.minutes} min',
                              icon: Icons.schedule_rounded),
                          infoChip(r.difficulty),
                        ],
                      ),
                    ),
                    trailing:
                    Icon(Icons.chevron_right_rounded, color: cMuted),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class RecipeDetailScreen extends StatefulWidget {
  const RecipeDetailScreen({super.key, required this.recipe});
  final Recipe recipe;

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  late int servings;

  @override
  void initState() {
    super.initState();
    servings = widget.recipe.servings;
  }

  double get scale => servings / widget.recipe.servings;

  Future<void> addToShopping() async {
    final items = await loadJsonList('shopping_list');
    for (final i in widget.recipe.ingredients) {
      items.add({'text': ingredientText(i, scale), 'done': false});
    }
    await saveJsonList('shopping_list', items);
    if (mounted) showSnack(context, 'Ingredients added to shopping list');
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.recipe;
    return Scaffold(
      appBar: AppBar(title: Text(r.title)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Wrap(
            spacing: 8,
            children: [
              infoChip('${r.minutes} min', icon: Icons.schedule_rounded),
              infoChip(r.difficulty, icon: Icons.signal_cellular_alt_rounded),
              infoChip('${r.steps.length} steps', icon: Icons.list_alt_rounded),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: softCard(18),
            child: Row(
              children: [
                Icon(Icons.people_alt_rounded, color: cMuted),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('Servings',
                      style: TextStyle(
                          color: cText, fontWeight: FontWeight.w800)),
                ),
                IconButton.filledTonal(
                  onPressed:
                  servings > 1 ? () => setState(() => servings--) : null,
                  icon: const Icon(Icons.remove_rounded),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Text('$servings',
                      style: TextStyle(
                          color: cText,
                          fontSize: 18,
                          fontWeight: FontWeight.w900)),
                ),
                IconButton.filledTonal(
                  onPressed:
                  servings < 20 ? () => setState(() => servings++) : null,
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
          ),
          sectionLabel('Ingredients'),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: softCard(18),
            child: Column(
              children: [
                for (final i in r.ingredients)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        const Icon(Icons.circle, size: 7, color: kTeal),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(ingredientText(i, scale),
                              style: TextStyle(color: cText, fontSize: 14.5)),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: addToShopping,
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 50)),
            icon: const Icon(Icons.add_shopping_cart_rounded),
            label: const Text('Add to shopping list'),
          ),
          sectionLabel('Method'),
          for (int i = 0; i < r.steps.length; i++)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: softCard(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 13,
                    backgroundColor: kTeal,
                    child: Text('${i + 1}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(r.steps[i],
                        style: TextStyle(
                            color: cText, fontSize: 14.5, height: 1.4)),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          GradientButton(
            label: 'Start Cooking Mode',
            icon: Icons.play_arrow_rounded,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    CookingModeScreen(recipe: r, servingsScale: scale),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------
// COOKING MODE (one step at a time, with timers and read-aloud)
// ---------------------------------------------------------------------
class CookingModeScreen extends StatefulWidget {
  const CookingModeScreen(
      {super.key, required this.recipe, required this.servingsScale});
  final Recipe recipe;
  final double servingsScale;

  @override
  State<CookingModeScreen> createState() => _CookingModeScreenState();
}

class _CookingModeScreenState extends State<CookingModeScreen> {
  int index = 0;
  final FlutterTts tts = FlutterTts();
  Timer? ticker;
  int remaining = 0;
  bool timerRunning = false;

  Recipe get r => widget.recipe;

  @override
  void dispose() {
    ticker?.cancel();
    tts.stop();
    super.dispose();
  }

  void goTo(int i) {
    ticker?.cancel();
    tts.stop();
    setState(() {
      index = i;
      timerRunning = false;
      remaining = r.stepTimers[i] * 60;
    });
  }

  @override
  void initState() {
    super.initState();
    remaining = r.stepTimers[0] * 60;
  }

  void startTimer() {
    if (timerRunning) {
      ticker?.cancel();
      setState(() => timerRunning = false);
      return;
    }
    if (remaining <= 0) remaining = r.stepTimers[index] * 60;
    setState(() => timerRunning = true);
    ticker = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (remaining <= 1) {
        t.cancel();
        setState(() {
          remaining = 0;
          timerRunning = false;
        });
        HapticFeedback.heavyImpact();
        SystemSound.play(SystemSoundType.alert);
        showSnack(context, 'Step timer finished');
      } else {
        setState(() => remaining--);
      }
    });
  }

  Future<void> finish() async {
    await incrementCounter('cooked_count');
    await recordActivity();
    if (!mounted) return;
    showSnack(context, 'Well done, chef! Recipe completed.');
    Navigator.pop(context);
  }

  String format(int s) =>
      '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final last = index == r.steps.length - 1;
    final hasTimer = r.stepTimers[index] > 0;
    return Scaffold(
      appBar: AppBar(
        title: Text(r.title),
        actions: [
          IconButton(
            tooltip: 'Read aloud',
            icon: const Icon(Icons.volume_up_rounded),
            onPressed: () => tts.speak(r.steps[index]),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Step ${index + 1} of ${r.steps.length}',
                style: TextStyle(
                    color: cMuted, fontWeight: FontWeight.w800, fontSize: 13)),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: (index + 1) / r.steps.length,
                minHeight: 7,
                backgroundColor: cSoft,
                valueColor: const AlwaysStoppedAnimation<Color>(kTeal),
              ),
            ),
            const SizedBox(height: 22),
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: softCard(24),
                child: SingleChildScrollView(
                  child: Text(
                    r.steps[index],
                    style: TextStyle(
                      color: cText,
                      fontSize: 22,
                      height: 1.45,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
            if (hasTimer) ...[
              const SizedBox(height: 16),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                decoration: softCard(18),
                child: Row(
                  children: [
                    const Icon(Icons.timer_outlined, color: kTeal),
                    const SizedBox(width: 10),
                    Text(format(remaining),
                        style: TextStyle(
                            color: cText,
                            fontSize: 26,
                            fontWeight: FontWeight.w900)),
                    const Spacer(),
                    FilledButton(
                      onPressed: startTimer,
                      child: Text(timerRunning ? 'Pause' : 'Start timer'),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: index == 0 ? null : () => goTo(index - 1),
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 54)),
                    child: const Text('Back'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: GradientButton(
                    label: last ? 'Finish' : 'Next step',
                    icon: last ? Icons.check_rounded : Icons.arrow_forward_rounded,
                    onPressed: last ? finish : () => goTo(index + 1),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
// SHOPPING LIST
// ---------------------------------------------------------------------
class ShoppingListScreen extends StatefulWidget {
  const ShoppingListScreen({super.key});

  @override
  State<ShoppingListScreen> createState() => _ShoppingListScreenState();
}

class _ShoppingListScreenState extends State<ShoppingListScreen> {
  List<Map<String, dynamic>> items = [];
  final TextEditingController controller = TextEditingController();
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> load() async {
    final list = await loadJsonList('shopping_list');
    if (!mounted) return;
    setState(() {
      items = list;
      loading = false;
    });
  }

  Future<void> add() async {
    final text = controller.text.trim();
    if (text.isEmpty) return;
    setState(() {
      items.add({'text': text, 'done': false});
      controller.clear();
    });
    await saveJsonList('shopping_list', items);
  }

  Future<void> toggle(int i) async {
    setState(() => items[i]['done'] = items[i]['done'] != true);
    await saveJsonList('shopping_list', items);
  }

  Future<void> remove(int i) async {
    setState(() => items.removeAt(i));
    await saveJsonList('shopping_list', items);
  }

  Future<void> clearDone() async {
    setState(() => items.removeWhere((e) => e['done'] == true));
    await saveJsonList('shopping_list', items);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Shopping List'),
        actions: [
          if (items.any((e) => e['done'] == true))
            TextButton(
              onPressed: clearDone,
              child: const Text('Clear done',
                  style: TextStyle(color: Colors.white)),
            ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    onSubmitted: (_) => add(),
                    style: TextStyle(color: cText),
                    decoration: toolInput('Add an item'),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.filled(
                  onPressed: add,
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? emptyState(Icons.shopping_basket_outlined,
                'Your list is empty')
                : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                for (int i = 0; i < items.length; i++)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: softCard(14),
                    child: CheckboxListTile(
                      value: items[i]['done'] == true,
                      onChanged: (_) => toggle(i),
                      activeColor: kTeal,
                      controlAffinity:
                      ListTileControlAffinity.leading,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      title: Text(
                        items[i]['text'].toString(),
                        style: TextStyle(
                          color: cText,
                          decoration: items[i]['done'] == true
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      secondary: IconButton(
                        icon: Icon(Icons.close_rounded,
                            color: cMuted),
                        onPressed: () => remove(i),
                      ),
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
// AI KITCHEN HELPER
// ---------------------------------------------------------------------
class AiKitchenScreen extends StatefulWidget {
  const AiKitchenScreen({super.key});

  @override
  State<AiKitchenScreen> createState() => _AiKitchenScreenState();
}

class _AiKitchenScreenState extends State<AiKitchenScreen> {
  final TextEditingController input = TextEditingController();
  int mode = 0;
  bool loading = false;
  String? answer;

  static const modes = ['Recipe from ingredients', 'Substitute'];

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  Future<void> ask() async {
    final text = input.text.trim();
    if (text.isEmpty || loading) return;
    FocusScope.of(context).unfocus();
    setState(() {
      loading = true;
      answer = null;
    });
    final prompt = mode == 0
        ? 'You are Cortex, a friendly cooking tutor. I have these ingredients: $text. '
        'Suggest one simple recipe I can cook. Give: dish name, extra ingredients '
        '(if any), numbered steps, and one safety tip. Plain text, no markdown symbols.'
        : 'You are Cortex, a friendly cooking tutor. I do not have this ingredient: '
        '$text. Suggest 3 easy substitutes with the amount to use and how the '
        'taste may change. Plain text, no markdown symbols.';
    final result = await askAi(prompt);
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
      appBar: AppBar(title: const Text('AI Kitchen Helper')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                for (int i = 0; i < modes.length; i++)
                  ButtonSegment(value: i, label: Text(modes[i])),
              ],
              selected: {mode},
              onSelectionChanged: (v) => setState(() {
                mode = v.first;
                answer = null;
              }),
            ),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: input,
            minLines: 2,
            maxLines: 4,
            style: TextStyle(color: cText),
            decoration: toolInput(
              mode == 0 ? 'Your ingredients' : 'Missing ingredient',
              hint: mode == 0
                  ? 'e.g. eggs, onion, tomato, rice'
                  : 'e.g. yogurt, baking powder',
            ),
          ),
          const SizedBox(height: 16),
          GradientButton(
            label: mode == 0 ? 'Suggest a recipe' : 'Find substitutes',
            icon: Icons.auto_awesome_rounded,
            loading: loading,
            onPressed: ask,
          ),
          if (answer != null) ...[
            const SizedBox(height: 18),
            AiAnswerCard(
              text: answer!,
              noteSubject: 'Cooking',
              noteTitle: mode == 0
                  ? 'Recipe idea: ${input.text.trim()}'
                  : 'Substitute for ${input.text.trim()}',
            ),
          ],
        ],
      ),
    );
  }
}

// Used by badges: how many recipes were cooked.
Future<int> cookedCount() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getInt('cooked_count') ?? 0;
}
