
import 'dart:io';

import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

class RecordingItem {
  final File file;
  final String category;
  final DateTime date;
  final bool isPhoto;

  RecordingItem({
    required this.file,
    required this.category,
    required this.date,
    required this.isPhoto,
  });
}

class MyRecordingsScreen extends StatefulWidget {
  const MyRecordingsScreen({super.key});

  @override
  State<MyRecordingsScreen> createState() => _MyRecordingsScreenState();
}

class _MyRecordingsScreenState extends State<MyRecordingsScreen> {
  late Future<List<RecordingItem>> recordingsFuture;
  String filter = 'All';

  @override
  void initState() {
    super.initState();
    recordingsFuture = loadRecordings();
  }

  Future<List<RecordingItem>> loadRecordings() async {
    final appDirectory = await getApplicationDocumentsDirectory();

    final List<RecordingItem> media = [];

    Future<void> scanFolder(
        String folderName,
        bool isPhoto,
        ) async {
      final rootDirectory = Directory(
        '${appDirectory.path}/SkillPilotAI/$folderName',
      );

      if (!await rootDirectory.exists()) return;

      await for (final categoryEntity
      in rootDirectory.list(followLinks: false)) {
        if (categoryEntity is! Directory) continue;

        final categoryName =
            categoryEntity.path.split(Platform.pathSeparator).last;

        await for (final entity
        in categoryEntity.list(followLinks: false)) {
          if (entity is! File) continue;

          final path = entity.path.toLowerCase();

          final validFile = isPhoto
              ? (path.endsWith('.jpg') ||
              path.endsWith('.jpeg') ||
              path.endsWith('.png') ||
              path.endsWith('.webp'))
              : path.endsWith('.mp4');

          if (!validFile) continue;

          media.add(
            RecordingItem(
              file: entity,
              category: categoryName,
              date: await entity.lastModified(),
              isPhoto: isPhoto,
            ),
          );
        }
      }
    }

    await scanFolder('recordings', false);
    await scanFolder('photos', true);

    media.sort((a, b) => b.date.compareTo(a.date));

    return media;
  }

  void refreshRecordings() {
    setState(() {
      recordingsFuture = loadRecordings();
    });
  }

  Future<void> deleteRecording(RecordingItem item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(item.isPhoto ? 'Delete photo?' : 'Delete video?'),
        content: Text(
          'Are you sure you want to permanently delete this ${item.isPhoto ? 'photo' : 'video'}?',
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
      await item.file.delete();

      if (!mounted) return;

      refreshRecordings();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${item.isPhoto ? 'Photo' : 'Video'} deleted successfully.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not delete this file.'),
        ),
      );
    }
  }

  Future<void> openItem(RecordingItem item) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => item.isPhoto
            ? PhotoViewerScreen(file: item.file, category: item.category)
            : VideoPlayerScreen(file: item.file, category: item.category),
      ),
    );
    if (mounted) refreshRecordings();
  }

  Future<void> renameRecording(RecordingItem item) async {
    final fileName = item.file.path.split(Platform.pathSeparator).last;
    final dot = fileName.lastIndexOf('.');
    final baseName = dot > 0 ? fileName.substring(0, dot) : fileName;
    final extension = dot > 0 ? fileName.substring(dot) : '';

    final controller = TextEditingController(text: baseName);
    final newName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Rename'),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (newName == null || newName.isEmpty || newName == baseName) return;

    final safe = newName.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');
    final target =
        '${item.file.parent.path}${Platform.pathSeparator}$safe$extension';

    String message;
    try {
      if (await File(target).exists()) {
        message = 'A file with this name already exists.';
      } else {
        await item.file.rename(target);
        message = 'Renamed successfully.';
        if (mounted) refreshRecordings();
      }
    } catch (_) {
      message = 'Could not rename this file.';
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String sizeText(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> showDetails(RecordingItem item) async {
    final size = await item.file.length();
    if (!mounted) return;

    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 78,
            child: Text(label,
                style: const TextStyle(
                    color: kMuted, fontWeight: FontWeight.w600)),
          ),
          Expanded(
            child: Text(value,
                style: TextStyle(
                    color: cText, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Details'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            row('Name', item.file.path.split(Platform.pathSeparator).last),
            row('Skill', item.category),
            row('Type', item.isPhoto ? 'Photo' : 'Video'),
            row('Size', sizeText(size)),
            row('Date', formatDate(item.date)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Recordings',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        backgroundColor: const Color(0xFF2E2A55),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: refreshRecordings,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: FutureBuilder<List<RecordingItem>>(
        future: recordingsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text('Unable to load saved media.'),
            );
          }

          final media = snapshot.data ?? [];

          if (media.isEmpty) {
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
                        color: cSoft,
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: const Icon(
                        Icons.perm_media_outlined,
                        size: 48,
                        color: Color(0xFF7A66C2),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'No saved media yet',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: cText,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final photoCount = media.where((item) => item.isPhoto).length;
          final videoCount = media.length - photoCount;

          final visible = media
              .where((item) =>
          filter == 'All' ||
              (filter == 'Photos' ? item.isPhoto : !item.isPhoto))
              .toList();

          return RefreshIndicator(
            onRefresh: () async {
              refreshRecordings();
              await recordingsFuture;
            },
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: [
                Text(
                  '${media.length} saved items  •  $photoCount photos  •  $videoCount videos',
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final name in const ['All', 'Photos', 'Videos'])
                      ChoiceChip(
                        label: Text(name),
                        selected: filter == name,
                        onSelected: (_) => setState(() => filter = name),
                      ),
                  ],
                ),
                const SizedBox(height: 14),

                for (final item in visible)
                  Card(
                    color: cCard,
                    elevation: 0,
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(
                        color: cBorder,
                      ),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: item.isPhoto
                            ? Image.file(
                          item.file,
                          height: 55,
                          width: 55,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              height: 55,
                              width: 55,
                              color: cSoft,
                              child: const Icon(
                                Icons.broken_image_outlined,
                                color: Color(0xFF7A66C2),
                              ),
                            );
                          },
                        )
                            : Container(
                          height: 55,
                          width: 55,
                          decoration: BoxDecoration(
                            color: cSoft,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.play_circle_fill_rounded,
                            color: Color(0xFF7A66C2),
                            size: 33,
                          ),
                        ),
                      ),
                      title: Text(
                        '${item.category} ${item.isPhoto ? 'Photo' : 'Video'}',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: cText,
                        ),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Text(
                          formatDate(item.date),
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ),
                      trailing: PopupMenuButton<String>(
                        icon: const Icon(Icons.more_vert_rounded,
                            color: kMuted),
                        shape: menuShape(),
                        onSelected: (value) {
                          switch (value) {
                            case 'open':
                              openItem(item);
                              break;
                            case 'rename':
                              renameRecording(item);
                              break;
                            case 'details':
                              showDetails(item);
                              break;
                            case 'delete':
                              deleteRecording(item);
                              break;
                          }
                        },
                        itemBuilder: (context) => [
                          menuEntry(
                              'open',
                              item.isPhoto
                                  ? Icons.image_outlined
                                  : Icons.play_circle_outline_rounded,
                              item.isPhoto ? 'View photo' : 'Play video'),
                          menuEntry('rename', Icons.edit_outlined, 'Rename'),
                          menuEntry(
                              'details', Icons.info_outline_rounded, 'Details'),
                          const PopupMenuDivider(),
                          menuEntry('delete', Icons.delete_outline, 'Delete',
                              danger: true),
                        ],
                      ),
                      onTap: () async {
                        if (item.isPhoto) {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PhotoViewerScreen(
                                file: item.file,
                                category: item.category,
                              ),
                            ),
                          );
                        } else {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => VideoPlayerScreen(
                                file: item.file,
                                category: item.category,
                              ),
                            ),
                          );
                        }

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

// FULL SCREEN PHOTO VIEWER

class PhotoViewerScreen extends StatelessWidget {
  final File file;
  final String category;

  const PhotoViewerScreen({
    super.key,
    required this.file,
    required this.category,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF2E2A55),
      appBar: AppBar(
        title: Text(category),
        backgroundColor: const Color(0xFF2E2A55),
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 0.5,
          maxScale: 4,
          child: Image.file(
            file,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return const Text(
                'Unable to open this photo.',
                style: TextStyle(color: Colors.white),
              );
            },
          ),
        ),
      ),
    );
  }
}

// VIDEO PLAYER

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

    controller.addListener(updatePlayer);
  }

  void updatePlayer() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    controller.removeListener(updatePlayer);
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
      backgroundColor: const Color(0xFF2E2A55),
      appBar: AppBar(
        title: Text(widget.category),
        backgroundColor: const Color(0xFF2E2A55),
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: hasError
            ? const Text(
          'Unable to play this video.',
          style: TextStyle(color: Colors.white),
        )
            : !controller.value.isInitialized
            ? const CircularProgressIndicator(
          color: Colors.white,
        )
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
                  playedColor: Color(0xFFF59E0B),
                  bufferedColor: Colors.white38,
                  backgroundColor: Colors.white24,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment:
                MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    durationText(controller.value.position),
                    style: const TextStyle(
                      color: Colors.white70,
                    ),
                  ),
                  Text(
                    durationText(controller.value.duration),
                    style: const TextStyle(
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
              IconButton(
                iconSize: 58,
                color: Colors.white,
                onPressed: () {
                  if (controller.value.isPlaying) {
                    controller.pause();
                  } else {
                    controller.play();
                  }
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
