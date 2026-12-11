import 'dart:io';

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:record/record.dart';

import '../../l10n/app_strings.dart';
import '../../state/app_state.dart';

class ElderHomeScreen extends StatelessWidget {
  const ElderHomeScreen({super.key, required this.onExit});

  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final elder = state.activeMember!;
    final task = state.tasksForActiveMember().firstOrNull;
    final grandkids = state.household!.children;

    return Scaffold(
      appBar: AppBar(
        title: Text(elder.displayName),
        leading: IconButton(icon: const Icon(Icons.close), onPressed: onExit),
        toolbarHeight: 64,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (task != null)
              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(120),
                  textStyle: const TextStyle(fontSize: 24),
                ),
                onPressed: () => state.markTaskDone(task.id),
                child: Text(S.tr(task.titleKey)),
              ),
            const SizedBox(height: 24),
            Text(
              'Grandchildren',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            for (final g in grandkids)
              ListTile(
                title: Text(g.displayName, style: const TextStyle(fontSize: 20)),
                subtitle: Text('Level ${g.level}'),
              ),
            const SizedBox(height: 16),
            FilledButton.tonal(
              onPressed: () => _recordStory(context, state),
              child: Text(S.tr('story_record')),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _recordStory(BuildContext context, AppState state) async {
    final recorder = AudioRecorder();
    if (!await recorder.hasPermission()) return;
    final dir = await getTemporaryDirectory();
    final path = '${dir.path}/story_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await recorder.start(const RecordConfig(encoder: AudioEncoder.aacLc), path: path);
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(S.tr('story_record')),
        content: const Text('Recording… tap Stop when finished.'),
        actions: [
          TextButton(
            onPressed: () async {
              final file = await recorder.stop();
              Navigator.pop(ctx);
              if (file != null) {
                final bytes = await File(file).readAsBytes();
                await state.uploadStoryAudio(bytes);
              }
            },
            child: const Text('Stop'),
          ),
        ],
      ),
    );
  }
}