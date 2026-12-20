
import 'package:flutter/material.dart';

import 'training_history_service.dart';

class TrainingHistoryScreen extends StatefulWidget {
  final String categoryName;

  const TrainingHistoryScreen({
    super.key,
    required this.categoryName,
  });

  @override
  State<TrainingHistoryScreen> createState() =>
      _TrainingHistoryScreenState();
}

class _TrainingHistoryScreenState
    extends State<TrainingHistoryScreen> {
  late Future<List<Map<String, dynamic>>> _historyFuture;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  void _loadHistory() {
    _historyFuture = TrainingHistoryService.getHistory().then(
          (history) => history.where((item) {
        final savedCategory =
            item['category']?.toString().trim().toLowerCase() ?? '';

        return savedCategory ==
            widget.categoryName.trim().toLowerCase();
      }).toList(),
    );
  }

  Future<void> _refreshHistory() async {
    setState(() {
      _loadHistory();
    });
    await _historyFuture;
  }

  String _formatDate(dynamic value) {
    if (value == null) return 'Date unavailable';

    final date = DateTime.tryParse(value.toString());

    if (date == null) return 'Date unavailable';

    return '${date.day}/${date.month}/${date.year} '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  Color _categoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'cooking':
        return Colors.orange;
      case 'gardening':
        return Colors.green;
      case 'laboratory':
        return Colors.blue;
      case 'art & craft':
        return Colors.purple;
      default:
        return const Color(0xFF5147A8);
    }
  }

  IconData _categoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'cooking':
        return Icons.restaurant;
      case 'gardening':
        return Icons.yard;
      case 'laboratory':
        return Icons.science;
      case 'art & craft':
        return Icons.palette;
      default:
        return Icons.school;
    }
  }

  Widget _buildHistoryCard(Map<String, dynamic> item) {
    final category = item['category']?.toString() ?? 'Unknown';
    final lesson = item['lessonTitle']?.toString() ?? 'Training';
    final totalSteps = item['totalSteps'] as int? ?? 0;
    final completedSteps = item['completedSteps'] as int? ?? 0;
    final skippedSteps = item['skippedSteps'] as int? ?? 0;
    final mistakes = item['mistakes'] as int? ?? 0;
    final score = item['score'] as int? ?? 0;

    final color = _categoryColor(category);
    final isCompleted = completedSteps == totalSteps &&
        totalSteps > 0 &&
        skippedSteps == 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 2,
      color: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: color.withValues(alpha: 0.12),
                  child: Icon(
                    _categoryIcon(category),
                    color: color,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category,
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        lesson,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isCompleted
                        ? Colors.green.withValues(alpha: 0.12)
                        : Colors.orange.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isCompleted ? 'Completed' : 'With Skips',
                    style: TextStyle(
                      color: isCompleted ? Colors.green : Colors.orange,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(
                  Icons.calendar_today,
                  size: 14,
                  color: Colors.grey,
                ),
                const SizedBox(width: 6),
                Text(
                  _formatDate(item['completedAt']),
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                _statItem(
                  'Steps',
                  '$completedSteps/$totalSteps',
                  Icons.check_circle_outline,
                ),
                _statItem(
                  'Skipped',
                  '$skippedSteps',
                  Icons.skip_next,
                ),
                _statItem(
                  'Mistakes',
                  '$mistakes',
                  Icons.error_outline,
                ),
                _statItem(
                  'Score',
                  '$score%',
                  Icons.stars_outlined,
                ),
              ],
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: totalSteps == 0
                    ? 0
                    : (completedSteps / totalSteps).clamp(0.0, 1.0),
                minHeight: 7,
                backgroundColor: Colors.grey.withValues(alpha: 0.15),
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statItem(String label, String value, IconData icon) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 19, color: const Color(0xFF5147A8)),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.history,
              size: 75,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 18),
            const Text(
              'No Training History Yet',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Complete a training session to see your progress here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${widget.categoryName} History',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF25245A),
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _historyFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Unable to load training history.'),
                  const SizedBox(height: 10),
                  ElevatedButton(
                    onPressed: _refreshHistory,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          final history = snapshot.data ?? [];

          if (history.isEmpty) {
            return _buildEmptyState();
          }

          return RefreshIndicator(
            onRefresh: _refreshHistory,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  '${history.length} Training Session${history.length == 1 ? '' : 's'}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 14),
                ...history.map(_buildHistoryCard),
              ],
            ),
          );
        },
      ),
    );
  }
}
