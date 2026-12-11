import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/enums.dart';
import '../../l10n/app_strings.dart';
import '../../state/app_state.dart';
import '../house/dollhouse_view.dart';

class ChildHomeScreen extends StatelessWidget {
  const ChildHomeScreen({super.key, required this.onExit});

  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final tasks = state.tasksForActiveMember();
    final h = state.household!;

    return Scaffold(
      backgroundColor: const Color(0xFFFFF0E0),
      appBar: AppBar(
        title: Text(state.activeMember?.displayName ?? S.tr('mode_child')),
        leading: IconButton(icon: const Icon(Icons.close), onPressed: onExit),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          DollhouseView(house: h.house),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () {
              final key = state.drawRandomCard('child');
              if (key == null) return;
              showDialog<void>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: Text(S.tr('surprise_me')),
                  content: Text(S.tr(key)),
                ),
              );
            },
            icon: const Icon(Icons.auto_awesome, size: 32),
            label: Text(S.tr('surprise_me'), style: const TextStyle(fontSize: 20)),
          ),
          const SizedBox(height: 24),
          for (final t in tasks)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Material(
                elevation: 2,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => state.markTaskDone(t.id),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const Icon(Icons.image_outlined, size: 48),
                        const SizedBox(height: 8),
                        Text(
                          S.tr(t.titleKey),
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),
                        if (t.status == TaskStatus.pending)
                          Text(S.tr('task_pending'))
                        else
                          Text(
                            S.tr('task_mark_done'),
                            style: TextStyle(
                              fontSize: 18,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}