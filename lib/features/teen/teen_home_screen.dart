import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_strings.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';

class TeenHomeScreen extends StatelessWidget {
  const TeenHomeScreen({super.key, required this.onExit});

  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final member = state.activeMember!;
    final tasks = state.tasksForActiveMember();

    return Theme(
      data: AppTheme.teenDark(),
      child: Scaffold(
        appBar: AppBar(
          title: Text(member.displayName),
          leading: IconButton(icon: const Icon(Icons.close), onPressed: onExit),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              '${S.tr('credit_label')}: ${member.coinsBalance}',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            for (final t in tasks)
              ListTile(
                title: Text(S.tr(t.titleKey)),
                trailing: TextButton(
                  onPressed: () => state.markTaskDone(t.id),
                  child: const Text('Done'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}