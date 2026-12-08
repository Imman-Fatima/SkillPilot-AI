
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

class RecordingItem {
  final File file;
  final String category;
  final DateTime date;

  RecordingItem({
    required this.file,
    required this.category,
    required this.date,
  });
}

class MyRecordingsScreen extends StatefulWidget {
  const MyRecordingsScreen({super.key});

  @override
  State<MyRecordingsScreen> createState() => _MyRecordingsScreenState();
}

class _MyRecordingsScreenState extends State<MyRecordingsScreen> {
  late Future<List<RecordingItem>> recordingsFuture;

  @override
  void initState() {
    super.initState();
    recordingsFuture = loadRecordings();
  }

  Future<List<RecordingItem>> loadRecordings() async {
    final appDirectory = await getApplicationDocumentsDirectory();

    final recordingsDirectory = Directory(
      '${appDirectory.path}/SkillPilotAI/recordings',
    );

    if (!await recordingsDirectory.exists()) {
      return [];
    }

    final List<RecordingItem> recordings = [];

    await for (final categoryEntity
    in recordingsDirectory.list(followLinks: false)) {
      if (categoryEntity is! Directory) continue;

      final categoryName =
          categoryEntity.path.split(Platform.pathSeparator).last;

      await for (final entity in categoryEntity.list(followLinks: false)) {
        if (entity is File &&
            entity.path.toLowerCase().endsWith('.mp4')) {
          recordings.add(
            RecordingItem(
              file: entity,
              category: categoryName,
              date: await entity.lastModified(),
            ),
          );
        }
      }
    }

    recordings.sort((a, b) => b.date.compareTo(a.date));
    return recordings;
  }

  void refreshRecordings() {
    setState(() {
      recordingsFuture = loadRecordings();
    });
  }

  Future<void> deleteRecording(RecordingItem recording) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete recording?'),
        content: const Text(
          'Are you sure you want to permanently delete this video?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await recording.file.delete();

      if (!mounted) return;

      refreshRecordings();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Recording deleted successfully.')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not delete recording.')),
      );
    }
  }

  String formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year;

    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';

    return '$day/$month/$year • $hour:$minute $period';
  }

  IconData categoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'cooking':
        return Icons.restaurant_outlined;
      case 'gardening':
        return Icons.eco_outlined;
      case 'art & craft':
        return Icons.palette_outlined;
      case 'laboratory':
        return Icons.science_outlined;
      case 'study & academics':
        return Icons.menu_book_outlined;
      default:
        return Icons.video_library_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text(
          'My Recordings',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF111C33),
        elevation: 0,
        actions: [
          IconButton(
            onPressed: refreshRecordings,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh recordings',
          ),
        ],
      ),
      body: FutureBuilder<List<RecordingItem>>(
        future: recordingsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text('Unable to load recordings.'),
            );
          }

          final recordings = snapshot.data ?? [];

          if (recordings.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      height: 100,
                      width: 100,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE4ECF9),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: const Icon(
                        Icons.video_library_outlined,
                        size: 48,
                        color: Color(0xFF1D4E9E),
                      ),
                    ),
                    const SizedBox(height: 22),
                    const Text(
                      'No recordings yet',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF111C33),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Your practice videos will appear here '
                          'after you record them.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF64748B),
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async => refreshRecordings(),
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: [
                Text(
                  '${recordings.length} saved '
                      '${recordings.length == 1 ? 'recording' : 'recordings'}',
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 14),
                for (final recording in recordings)
                  Card(
                    color: Colors.white,
                    elevation: 0,
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: const BorderSide(
                        color: Color(0xFFE2E8F0),
                      ),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      leading: Container(
                        height: 50,
                        width: 50,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE4ECF9),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.play_circle_fill_rounded,
                          color: Color(0xFF1D4E9E),
                          size: 31,
                        ),
                      ),
                      title: Text(
                        recording.category,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF111C33),
                        ),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Text(
                          formatDate(recording.date),
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ),
                      trailing: PopupMenuButton<String>(
                        onSelected: (value) {
                          if (value == 'delete') {
                            deleteRecording(recording);
                          }
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(Icons.delete_outline,
                                    color: Colors.red),
                                SizedBox(width: 9),
                                Text('Delete'),
                              ],
                            ),
                          ),
                        ],
                      ),
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => VideoPlayerScreen(
                              file: recording.file,
                              category: recording.category,
                            ),
                          ),
                        );

                        if (mounted) refreshRecordings();
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class VideoPlayerScreen extends StatefulWidget {
  final File file;
  final String category;

  const VideoPlayerScreen({
    super.key,
    required this.file,
    required this.category,
  });

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  late final VideoPlayerController controller;
  bool hasError = false;

  @override
  void initState() {
    super.initState();

    controller = VideoPlayerController.file(widget.file)
      ..initialize().then((_) {
        if (mounted) setState(() {});
      }).catchError((error) {
        if (mounted) {
          setState(() => hasError = true);
        }
      });
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  String durationText(Duration duration) {
    final minutes = duration.inMinutes.toString().padLeft(2, '0');
    final seconds =
    (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B1F44),
      appBar: AppBar(
        title: Text(widget.category),
        backgroundColor: const Color(0xFF0B1F44),
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: hasError
            ? const Text(
          'Unable to play this video.',
          style: TextStyle(color: Colors.white),
        )
            : !controller.value.isInitialized
            ? const CircularProgressIndicator(color: Colors.white)
            : Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AspectRatio(
                aspectRatio: controller.value.aspectRatio,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: VideoPlayer(controller),
                ),
              ),
              const SizedBox(height: 20),
              VideoProgressIndicator(
                controller,
                allowScrubbing: true,
                colors: const VideoProgressColors(
                  playedColor: Color(0xFFFF8A4C),
                  bufferedColor: Colors.white38,
                  backgroundColor: Colors.white24,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    durationText(controller.value.position),
                    style: const TextStyle(color: Colors.white70),
                  ),
                  Text(
                    durationText(controller.value.duration),
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
              ),
              IconButton(
                iconSize: 58,
                color: Colors.white,
                onPressed: () {
                  setState(() {
                    if (controller.value.isPlaying) {
                      controller.pause();
                    } else {
                      controller.play();
                    }
                  });
                },
                icon: Icon(
                  controller.value.isPlaying
                      ? Icons.pause_circle_filled
                      : Icons.play_circle_fill,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
