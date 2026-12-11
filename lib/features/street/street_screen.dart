import 'package:flutter/material.dart';

import '../../l10n/app_strings.dart';
import '../../state/app_state.dart';

class StreetScreen extends StatelessWidget {
  const StreetScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final street = state.street;
    if (street == null) {
      return Center(child: Text(S.tr('street_invite')));
    }
    final project = street.project;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(street.name, style: Theme.of(context).textTheme.headlineSmall),
        ListTile(
          title: Text(S.tr('street_invite')),
          subtitle: Text(street.inviteCode),
        ),
        ListTile(
          title: Text(S.tr('street_visit')),
          subtitle: const Text('View-only — no rankings'),
          onTap: () {
            showDialog<void>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text(S.tr('street_visit')),
                content: const Text('You are visiting a neighbour house (demo).'),
              ),
            );
          },
        ),
        ListTile(
          title: Text(S.tr('street_gift')),
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Preset seed gift sent')),
            );
          },
        ),
        if (project != null) ...[
          Text(S.tr('street_cobuild')),
          Text(S.tr(project.titleKey)),
          LinearProgressIndicator(
            value: project.currentProgress / project.targetProgress,
          ),
          Text('${project.currentProgress} / ${project.targetProgress}'),
        ],
      ],
    );
  }
}