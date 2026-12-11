import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/enums.dart';
import '../../l10n/app_strings.dart';
import '../../state/app_state.dart';
import '../../widgets/parent_gate.dart';
import '../child/child_home_screen.dart';
import '../elder/elder_home_screen.dart';
import '../modes/parent_dashboard.dart';
import '../teen/teen_home_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final h = state.household;
    if (h == null) {
      return const SizedBox.shrink();
    }

    if (state.pendingBadge != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showBadge(context, state);
      });
    }

    switch (state.uiMode) {
      case UIMode.child:
        return ChildHomeScreen(
          onExit: () => _switchMode(context, UIMode.parent),
        );
      case UIMode.teen:
        return TeenHomeScreen(onExit: () => _switchMode(context, UIMode.parent));
      case UIMode.elder:
        return ElderHomeScreen(onExit: () => _switchMode(context, UIMode.parent));
      case UIMode.parent:
        return ParentDashboard(tab: tab, onTab: (i) => setState(() => tab = i));
    }
  }

  Future<void> _showBadge(BuildContext context, AppState state) async {
    final b = state.pendingBadge!;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(S.tr('celebration_badge')),
        content: Text(S.tr(b.titleKey)),
        actions: [
          TextButton(
            onPressed: () {
              state.clearBadgeCelebration();
              Navigator.pop(ctx);
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _switchMode(BuildContext context, UIMode mode) async {
    final state = context.read<AppState>();
  if (mode == UIMode.parent) {
      state.uiMode = UIMode.parent;
      await state.save();
      return;
    }
    final ok = await showParentGate(context, state);
    if (!ok || !context.mounted) return;
    state.uiMode = mode;
    if (mode == UIMode.child && state.household!.children.isNotEmpty) {
      state.activeMemberId = state.household!.children.first.id;
    } else if (mode == UIMode.elder) {
      final elder = state.household!.members
          .where((m) => m.role == MemberRole.elder)
          .firstOrNull;
      if (elder != null) state.activeMemberId = elder.id;
    } else if (mode == UIMode.teen) {
      final teen = state.household!.children
          .where((m) => m.isTeenSkin)
          .firstOrNull;
      if (teen != null) state.activeMemberId = teen.id;
    }
    await state.save();
  }
}