import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/enums.dart';
import '../domain/models.dart';
import '../l10n/app_strings.dart';

class TaskTemplate {
  TaskTemplate({
    required this.id,
    required this.titleKey,
    required this.attribute,
    required this.minutes,
    required this.difficulty,
    required this.xp,
    required this.coins,
    required this.confirmation,
    this.manualConfirmDefault = false,
  });

  final String id;
  final String titleKey;
  final LifeAttribute attribute;
  final int minutes;
  final TaskDifficulty difficulty;
  final int xp;
  final int coins;
  final ConfirmationTier confirmation;
  final bool manualConfirmDefault;
}

class ContentTables {
  ContentTables._();

  static List<TaskTemplate> starterTasks = [];
  static List<Map<String, dynamic>> gameShopItems = [];
  static List<Map<String, dynamic>> rewardTemplates = [];
  static Map<String, List<Map<String, dynamic>>> randomPools = {};

  static Future<void> load() async {
    final taskRaw = await rootBundle.loadString('assets/data/starter_tasks.json');
    final taskJson = jsonDecode(taskRaw) as Map<String, dynamic>;
    starterTasks = [];
    for (final entry in taskJson.entries) {
      for (final item in entry.value as List<dynamic>) {
        starterTasks.add(_taskFromJson(item as Map<String, dynamic>));
      }
    }

    final shopRaw = await rootBundle.loadString('assets/data/game_shop.json');
    final shopJson = jsonDecode(shopRaw) as Map<String, dynamic>;
    gameShopItems = [];
    for (final list in shopJson.values) {
      gameShopItems.addAll((list as List).cast<Map<String, dynamic>>());
    }

    final rewardRaw =
        await rootBundle.loadString('assets/data/reward_templates.json');
    final rewardJson = jsonDecode(rewardRaw) as Map<String, dynamic>;
    rewardTemplates =
        (rewardJson['templates'] as List).cast<Map<String, dynamic>>();

    final randomRaw =
        await rootBundle.loadString('assets/data/random_cards.json');
    final randomJson = jsonDecode(randomRaw) as Map<String, dynamic>;
    randomPools = randomJson.map(
      (k, v) => MapEntry(k, (v as List).cast<Map<String, dynamic>>()),
    );
  }

  static TaskTemplate _taskFromJson(Map<String, dynamic> j) {
    return TaskTemplate(
      id: j['id'] as String,
      titleKey: j['titleKey'] as String,
      attribute: LifeAttribute.values.byName(j['attribute'] as String),
      minutes: j['minutes'] as int? ?? 0,
      difficulty: _difficulty(j['difficulty'] as String?),
      xp: j['xp'] as int,
      coins: j['coins'] as int,
      confirmation: _confirmation(j['confirmation'] as String),
      manualConfirmDefault: j['manualConfirmDefault'] as bool? ?? false,
    );
  }

  static TaskDifficulty _difficulty(String? raw) {
    if (raw == null || raw == 'micro') return TaskDifficulty.micro;
    return TaskDifficulty.values.byName(raw);
  }

  static ConfirmationTier _confirmation(String raw) => switch (raw) {
        'parent' => ConfirmationTier.parent,
        'assigner' => ConfirmationTier.assigner,
        'imported' => ConfirmationTier.imported,
        'self_report' => ConfirmationTier.selfReport,
        _ => ConfirmationTier.values.byName(raw),
      };

  static List<GameTask> buildStarterTasksForHousehold({
    required Household household,
    required List<String> adultGoalKeys,
    required List<int> childAges,
  }) {
    final tasks = <GameTask>[];
    final adult = household.adults.isNotEmpty ? household.adults.first : null;
    final partner = household.adults.length > 1 ? household.adults[1] : adult;

    for (final template in starterTasks) {
      Member? assignee;
      Member? assigner;
      TaskType type = TaskType.assigned;

      if (template.confirmation == ConfirmationTier.parent) {
        final child = household.children.isNotEmpty
            ? household.children.first
            : null;
        if (child == null) continue;
        assignee = child;
        type = TaskType.childTask;
      } else if (template.confirmation == ConfirmationTier.imported ||
          template.confirmation == ConfirmationTier.selfReport) {
        assignee = adult;
        type = TaskType.autoImported;
      } else if (template.confirmation == ConfirmationTier.assigner) {
        assignee = adult;
        assigner = partner;
        type = TaskType.assigned;
      }

      if (assignee == null) continue;

      tasks.add(
        GameTask(
          id: '${template.id}_${assignee.id}',
          titleKey: template.titleKey,
          assigneeMemberId: assignee.id,
          assignerMemberId: assigner?.id,
          type: type,
          attribute: template.attribute,
          difficulty: template.difficulty,
          estMinutes: template.minutes,
          baseCoins: template.coins,
          baseXp: template.xp,
          confirmation: template.confirmation,
          manualConfirmRequired: template.manualConfirmDefault,
          createdAt: DateTime.now(),
        ),
      );
      if (tasks.length >= 12) break;
    }

    return tasks;
  }

  static List<RewardItem> buildStarterRewards() {
    return rewardTemplates
        .map(
          (t) => RewardItem(
            id: t['id'] as String,
            titleKey: t['titleKey'] as String,
            costCoins: t['costCoins'] as int,
          ),
        )
        .toList();
  }

  static String randomCardText(String pool, String id) {
    final card = randomPools[pool]?.firstWhere(
      (c) => c['id'] == id,
      orElse: () => {'textKey': 'random_default'},
    );
    return S.tr(card!['textKey'] as String);
  }
}