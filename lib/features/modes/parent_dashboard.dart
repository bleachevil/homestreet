import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/app_brand.dart';
import '../../domain/enums.dart';
import '../../domain/economy.dart';
import '../../domain/models.dart';
import '../../l10n/app_strings.dart';
import '../../services/api_config.dart';
import '../../state/app_state.dart';
import '../../widgets/parent_gate.dart';
import '../../widgets/pet_sprite.dart';
import '../house/dollhouse_view.dart';
import '../shops/shops_screen.dart';
import '../street/street_screen.dart';

class ParentDashboard extends StatelessWidget {
  const ParentDashboard({
    super.key,
    required this.tab,
    required this.onTab,
  });

  final int tab;
  final ValueChanged<int> onTab;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final h = state.household!;

    final pages = [
      _HomeTab(household: h, state: state),
      _TasksTab(state: state),
      _QueueTab(state: state),
      ShopsScreen(household: h, member: state.activeMember!),
      StreetScreen(state: state),
      _SettingsTab(state: state),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(AppBrand.displayName),
        actions: [
          PopupMenuButton<UIMode>(
            tooltip: S.tr('switch_mode'),
            onSelected: (mode) async {
              if (mode == UIMode.parent) return;
              final ok = await showParentGate(context, state);
              if (!ok || !context.mounted) return;
              state.uiMode = mode;
              if (mode == UIMode.child && h.children.isNotEmpty) {
                state.activeMemberId = h.children.first.id;
              }
              await state.save();
            },
            itemBuilder: (ctx) => [
              PopupMenuItem(value: UIMode.child, child: Text(S.tr('mode_child'))),
              PopupMenuItem(value: UIMode.teen, child: Text(S.tr('mode_teen'))),
              PopupMenuItem(value: UIMode.elder, child: Text(S.tr('mode_elder'))),
            ],
          ),
        ],
      ),
      body: pages[tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: onTab,
        destinations: [
          NavigationDestination(icon: const Icon(Icons.home_outlined), label: S.tr('tab_home')),
          NavigationDestination(icon: const Icon(Icons.task_alt), label: S.tr('tab_tasks')),
          NavigationDestination(icon: const Icon(Icons.today), label: S.tr('tab_queue')),
          NavigationDestination(icon: const Icon(Icons.storefront), label: S.tr('tab_shops')),
          NavigationDestination(icon: const Icon(Icons.signpost_outlined), label: S.tr('tab_street')),
          NavigationDestination(icon: const Icon(Icons.settings), label: S.tr('tab_settings')),
        ],
      ),
    );
  }
}

class _HomeTab extends StatelessWidget {
  const _HomeTab({required this.household, required this.state});

  final Household household;
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final m = state.activeMember!;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        DollhouseView(house: household.house),
        if (household.pet != null)
          Center(child: PetSprite(species: household.pet!.species, height: 100)),
        const SizedBox(height: 12),
        if (household.playMode == PlayMode.household)
          _TreasuryCard(treasury: household.treasury),
        if (household.playMode == PlayMode.solo) _WishJarCard(household: household, state: state),
        ListTile(
          title: Text(m.displayName),
          subtitle: Text('XP ${m.xp} · ${S.tr('coins_label')} ${m.coinsBalance}'),
        ),
        _HiddenSilhouettes(household: household, member: m),
        FilledButton.tonal(
          onPressed: () => state.importHealthFromHealthKit(),
          child: Text(S.tr('health_import')),
        ),
        if (household.playMode == PlayMode.solo)
          TextButton(
            onPressed: () => state.upgradeSoloToHousehold(),
            child: Text(S.tr('upgrade_household')),
          ),
      ],
    );
  }
}

class _TreasuryCard extends StatelessWidget {
  const _TreasuryCard({required this.treasury});

  final Treasury treasury;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(S.tr('treasury')),
        subtitle: Text('${treasury.balance} · bounty ${treasury.bountySpentThisWeek}/${treasury.weeklyBountyBudget}'),
      ),
    );
  }
}

class _WishJarCard extends StatelessWidget {
  const _WishJarCard({required this.household, required this.state});

  final Household household;
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final jar = household.wishJar;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(S.tr('wish_jar'), style: Theme.of(context).textTheme.titleMedium),
            LinearProgressIndicator(
              value: jar.targetCoins == 0 ? 0 : jar.lockedCoins / jar.targetCoins,
            ),
            Text('${jar.lockedCoins} / ${jar.targetCoins}'),
            TextButton(
              onPressed: () async {
                await state.setWishJar('Headphones', 500, 50);
              },
              child: const Text('+50 to jar (demo)'),
            ),
          ],
        ),
      ),
    );
  }
}

class _HiddenSilhouettes extends StatelessWidget {
  const _HiddenSilhouettes({required this.household, required this.member});

  final Household household;
  final Member member;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            ListTile(
              leading: const Icon(Icons.help_outline),
              title: Text(member.hiddenSkillRevealed ? '???' : '???'),
              subtitle: Text(S.tr('hidden_skill_hint')),
            ),
            if (household.playMode == PlayMode.household) ...[
              ListTile(
                leading: const Icon(Icons.home_outlined),
                subtitle: Text(S.tr('hidden_trait_hint')),
              ),
              if (household.adults.length >= 2)
                ListTile(
                  leading: const Icon(Icons.favorite_border),
                  subtitle: Text(S.tr('hidden_couple_hint')),
                ),
            ],
            if (member.earnedBadgeIds.isNotEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 8,
                  children: [
                    for (final id in member.earnedBadgeIds)
                      Chip(label: Text(S.tr('badge_$id'))),
                  ],
                ),
              ),
            Text(S.tr('badge_wall_footer'), style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _TasksTab extends StatelessWidget {
  const _TasksTab({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final tasks = state.household!.tasks;
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: tasks.length,
      itemBuilder: (ctx, i) {
        final t = tasks[i];
        return Card(
          child: ListTile(
            title: Text(S.tr(t.titleKey)),
            subtitle: Text('${t.status.name} · ${t.baseXp} XP'),
            trailing: IconButton(
              icon: const Icon(Icons.check_circle_outline),
              onPressed: () => state.markTaskDone(t.id),
            ),
          ),
        );
      },
    );
  }
}

class _QueueTab extends StatelessWidget {
  const _QueueTab({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final pending = state.pendingTasks();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(S.tr('tab_queue'), style: Theme.of(context).textTheme.titleLarge),
        if (state.lastEconomyMessageKey != null)
          Text(S.tr(state.lastEconomyMessageKey!)),
        ...pending.map(
          (t) => Card(
            child: ListTile(
              title: Text(S.tr(t.titleKey)),
              subtitle: Text(S.tr('task_pending')),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.flag_outlined),
                    onPressed: () => state.flagTask(t.id),
                  ),
                  FilledButton(
                    onPressed: () async {
                      final start = DateTime.now();
                      await state.confirmTask(t.id);
                      final secs = DateTime.now().difference(start).inMilliseconds / 1000.0;
                      await state.logConfirmBatch(secs);
                    },
                    child: Text(S.tr('task_confirm')),
                  ),
                ],
              ),
            ),
          ),
        ),
        OutlinedButton(
          onPressed: () => state.runDayEndAutoConfirm(),
          child: const Text('Run day-end auto-confirm (demo)'),
        ),
      ],
    );
  }
}

class _SettingsTab extends StatelessWidget {
  const _SettingsTab({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ListTile(
          title: Text(S.tr('settlement_sunday')),
          subtitle: Text(S.tr('settlement_skip_ok')),
          trailing: FilledButton(
            onPressed: () async {
              final h = state.household!;
              final cost = EconomyEngine.sundaySettlementCost(h);
              if (h.playMode == PlayMode.solo) {
                final m = state.activeMember!;
                if (m.coinsBalance >= cost) m.coinsBalance -= cost;
              } else if (h.treasury.balance >= cost) {
                h.treasury.balance -= cost;
              }
              EconomyEngine.runWeeklyTreasuryGrant(h);
              await state.save();
            },
            child: const Text('Pay'),
          ),
        ),
        ListTile(
          title: Text(S.tr('photo_wall')),
          subtitle: Text('${S.tr('photo_quota')}: ${state.household!.photoCountThisMonth}/10'),
        ),
        ListTile(
          title: Text(S.tr('yearbook_export')),
          trailing: IconButton(
            icon: const Icon(Icons.picture_as_pdf_outlined),
            onPressed: () async {
              final path = await state.downloadYearbookPath();
              if (path != null && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Saved: $path')),
                );
              }
            },
          ),
        ),
        ListTile(
          title: Text(S.tr('photo_add')),
          subtitle: Text('${state.photoWallUrls.length} on wall'),
          trailing: IconButton(
            icon: const Icon(Icons.add_a_photo_outlined),
            onPressed: () async {
              final ok = await showParentGate(context, state);
              if (!ok) return;
              final pick = await ImagePicker().pickImage(source: ImageSource.gallery);
              if (pick == null) return;
              final bytes = await pick.readAsBytes();
              await state.uploadPhoto(bytes, pick.name);
            },
          ),
        ),
        ListTile(
          title: Text(S.tr('pilot_deposit')),
          onTap: () => state.logPilotEvent('willingness_deposit'),
        ),
        ListTile(
          title: Text(S.tr('delete_account')),
          onTap: () async {
            final ok = await showParentGate(context, state);
            if (!ok) return;
            final confirm = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text(S.tr('delete_account')),
                content: Text(S.tr('account_delete_confirm')),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                  FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
                ],
              ),
            );
            if (confirm == true) await state.deleteAccount();
          },
        ),
        ListTile(
          title: const Text('Privacy & deletion'),
          onTap: () => launchUrl(Uri.parse('${ApiConfig.baseUrl}/account-delete')),
        ),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text(S.tr(AppBrand.phase1PurchasePromiseKey)),
        ),
      ],
    );
  }
}