import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../data/content_tables.dart';
import '../domain/economy.dart';
import '../domain/enums.dart';
import '../domain/models.dart';
import '../services/api_client.dart';
import '../services/api_config.dart';
import '../services/auth_service.dart';
import '../services/health_service.dart';
import '../services/iap_catalog.dart';
import '../services/pilot_service.dart';
import '../services/sync_service.dart';

class AppState extends ChangeNotifier {
  AppState();

  static const _storageKey = 'homelife_state_v1';
  static const demoPin = '1234';

  final authService = AuthService();
  final healthService = HealthService();
  final _uuid = const Uuid();
  int clientRev = 0;
  int stepBaseline = 4000;
  List<String> photoWallUrls = [];
  List<Map<String, dynamic>> storyArchive = [];
  bool signedIn = false;
  Household? household;
  Street? street;
  Street? demoVisitTarget;
  UIMode uiMode = UIMode.parent;
  String? activeMemberId;
  BadgeCelebration? pendingBadge;
  String? lastEconomyMessageKey;
  String parentPin = demoPin;
  bool onboardingComplete = false;
  final Set<String> _randomCooldownKeys = {};

  String get dayKey =>
      DateTime.now().toIso8601String().split('T').first;

  Future<void> bootstrap() async {
    await ContentTables.load();
    await IapCatalog.load();
    await authService.loadToken();
    signedIn = authService.token != null;
    final prefs = await SharedPreferences.getInstance();
    stepBaseline = prefs.getInt('step_baseline') ?? 4000;
    final raw = prefs.getString(_storageKey);
    if (raw != null) {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      household = Household.fromJson(json['household'] as Map<String, dynamic>);
      if (json['street'] != null) {
        street = Street.fromJson(json['street'] as Map<String, dynamic>);
      }
      uiMode = UIMode.values.byName(json['uiMode'] as String? ?? 'parent');
      activeMemberId = json['activeMemberId'] as String?;
      parentPin = json['parentPin'] as String? ?? demoPin;
      onboardingComplete = json['onboardingComplete'] as bool? ?? true;
    }
    notifyListeners();
  }

  Future<void> save() async {
    notifyListeners();
    await _persist();
    await _syncToCloud();
  }

  Future<void> _syncToCloud() async {
    final token = authService.token;
    final h = household;
    if (token == null || h == null) return;
    try {
      final sync = SyncService(ApiClient(token: token));
      clientRev += 1;
      final badges = await sync.push(
        household: h,
        street: street,
        clientRev: clientRev,
      );
      for (final b in badges) {
        pendingBadge = BadgeCelebration(
          badgeId: b['badgeId'] as String,
          titleKey: b['titleKey'] as String,
          tier: b['tier'] as String? ?? 'bronze',
        );
      }
    } catch (_) {
      // Offline-first: local state remains source until server reachable.
    }
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode({
        'household': household?.toJson(),
        'street': street?.toJson(),
        'uiMode': uiMode.name,
        'activeMemberId': activeMemberId,
        'parentPin': parentPin,
        'onboardingComplete': onboardingComplete,
      }),
    );
  }

  Future<void> startSolo({
    required List<String> goalKeys,
    required PetSpecies pet,
  }) async {
    final memberId = _uuid.v4();
    final h = Household(
      id: _uuid.v4(),
      name: 'My place',
      playMode: PlayMode.solo,
      members: [
        Member(
          id: memberId,
          displayName: 'You',
          role: MemberRole.adult,
          hobbyKeys: ['reading', 'cooking'],
        ),
      ],
      house: HouseState(
        isSoloApartment: true,
        expansionStage: 'apartment',
        roomIds: ['studio'],
      ),
      pet: PetState(species: pet, name: 'Companion'),
      chapterGoalKey: goalKeys.isNotEmpty ? goalKeys.first : 'goal_fitness',
    );
    h.tasks = ContentTables.buildStarterTasksForHousehold(
      household: h,
      adultGoalKeys: goalKeys,
      childAges: const [],
    );
    household = h;
    activeMemberId = memberId;
    onboardingComplete = true;
    uiMode = UIMode.parent;
    await _enrollPilot(cohort: 'solo');
    await save();
  }

  Future<void> startHousehold({
    required int adultCount,
    required List<int> childAges,
    required List<String> goalKeys,
    required PetSpecies pet,
    required bool childConsent,
  }) async {
    final members = <Member>[];
    for (var i = 0; i < adultCount; i++) {
      members.add(
        Member(
          id: _uuid.v4(),
          displayName: i == 0 ? 'Parent' : 'Co-parent',
          role: MemberRole.adult,
        ),
      );
    }
    for (final age in childAges) {
      members.add(
        Member(
          id: _uuid.v4(),
          displayName: 'Child $age',
          role: MemberRole.child,
          ageYears: age,
          isTeenSkin: age >= 13,
        ),
      );
    }
  final h = Household(
      id: _uuid.v4(),
      name: 'Our home',
      members: members,
      pet: PetState(species: pet, name: 'Companion'),
      childConsentRecorded: childConsent,
    );
    h.rewards = ContentTables.buildStarterRewards();
    h.tasks = ContentTables.buildStarterTasksForHousehold(
      household: h,
      adultGoalKeys: goalKeys,
      childAges: childAges,
    );
    household = h;
    activeMemberId = members.first.id;
    onboardingComplete = true;
    uiMode = UIMode.parent;

    street = Street(
      id: _uuid.v4(),
      name: 'Kin Street',
      inviteCode: _randomInvite(),
      householdIds: [h.id],
      project: StreetProject(
        id: _uuid.v4(),
        titleKey: 'street_project_park',
        targetProgress: 100,
        currentProgress: 0,
      ),
    );
    h.streetId = street!.id;

    await _enrollPilot(cohort: 'household');
    await save();
  }

  Future<void> loadDemoHousehold() async {
    parentPin = demoPin;
    final parent1 = Member(id: 'demo_parent_1', displayName: 'Alex', role: MemberRole.adult);
    final parent2 = Member(id: 'demo_parent_2', displayName: 'Sam', role: MemberRole.adult);
    final child = Member(id: 'demo_child', displayName: 'River', role: MemberRole.child, ageYears: 8);
    final elder = Member(id: 'demo_elder', displayName: 'Gran', role: MemberRole.elder, ageYears: 72);

    final h = Household(
      id: 'demo_household',
      name: 'Demo Family',
      members: [parent1, parent2, child, elder],
      pet: PetState(species: PetSpecies.shiba, name: 'Miso'),
      childConsentRecorded: true,
    );
    h.rewards = ContentTables.buildStarterRewards();
    h.tasks = ContentTables.buildStarterTasksForHousehold(
      household: h,
      adultGoalKeys: const ['goal_fitness', 'goal_housework'],
      childAges: const [8],
    );

    street = Street(
      id: 'demo_street',
      name: 'Demo Street',
      inviteCode: 'DEMO01',
      householdIds: [h.id, 'demo_household_2'],
      project: StreetProject(
        id: 'demo_project',
        titleKey: 'street_project_park',
        targetProgress: 100,
        currentProgress: 42,
      ),
    );
    h.streetId = street!.id;
    demoVisitTarget = Street(
      id: 'demo_street',
      name: 'Demo Street',
      inviteCode: 'DEMO01',
      householdIds: [h.id, 'demo_household_2'],
      project: street!.project,
    );

    household = h;
    activeMemberId = parent1.id;
    onboardingComplete = true;
    uiMode = UIMode.parent;
    await _persist();
    notifyListeners();
  }

  Member? get activeMember =>
      household?.memberById(activeMemberId ?? '') ?? household?.members.first;

  List<GameTask> tasksForActiveMember() {
    final h = household;
    if (h == null) return [];
    final id = activeMember?.id;
    if (id == null) return [];
    return h.tasks.where((t) => t.assigneeMemberId == id).toList();
  }

  List<GameTask> pendingTasks() {
    final h = household;
    if (h == null) return [];
    return h.tasks.where((t) => t.status == TaskStatus.pending).toList();
  }

  Future<void> markTaskDone(String taskId) async {
    final h = household;
    if (h == null) return;
    final task = h.tasks.firstWhere((t) => t.id == taskId);
    final assignee = h.memberById(task.assigneeMemberId);
    if (assignee == null) return;

    task.completionsToday += 1;

    if (task.type == TaskType.childTask ||
        (uiMode == UIMode.child && assignee.isChild)) {
      task.status = TaskStatus.pending;
      await _persist();
      notifyListeners();
      return;
    }

    if (task.confirmation == ConfirmationTier.assigner && task.assignerMemberId != null) {
      task.status = TaskStatus.pending;
      await _persist();
      notifyListeners();
      return;
    }

    await _verifyTask(task, verifierMemberId: activeMember?.id);
  }

  Future<void> confirmTask(String taskId) async {
    final task = household!.tasks.firstWhere((t) => t.id == taskId);
    await _verifyTask(task, verifierMemberId: activeMember?.id);
  }

  Future<void> flagTask(String taskId) async {
    final task = household!.tasks.firstWhere((t) => t.id == taskId);
    task.status = TaskStatus.flagged;
    lastEconomyMessageKey = 'flag_reason';
    await _persist();
    notifyListeners();
  }

  Future<void> runDayEndAutoConfirm() async {
    final h = household;
    if (h == null) return;
    for (final task in h.tasks) {
      if (task.status != TaskStatus.pending) continue;
      if (task.manualConfirmRequired) continue;
      await _verifyTask(task, verifierMemberId: h.adults.first.id);
    }
  }

  Future<void> _verifyTask(GameTask task, {String? verifierMemberId}) async {
    final h = household!;
    final assignee = h.memberById(task.assigneeMemberId)!;
    final result = EconomyEngine.verifyTask(
      household: h,
      task: task,
      assignee: assignee,
      dayKey: dayKey,
      verifierMemberId: verifierMemberId,
    );
    task.status = TaskStatus.verified;
    lastEconomyMessageKey = result.coinsSkippedReason;

    if (street?.project != null && result.xpAwarded > 0) {
      street!.project!.currentProgress =
          (street!.project!.currentProgress + 1).clamp(0, 9999);
    }

    _maybeAwardFirstStepsBadge(assignee);
    h.house.level += result.xpAwarded > 30 ? 1 : 0;

    await _persist();
    notifyListeners();
  }

  void _maybeAwardFirstStepsBadge(Member member) {
    if (member.earnedBadgeIds.contains('first_steps')) return;
    member.earnedBadgeIds = [...member.earnedBadgeIds, 'first_steps'];
    pendingBadge = BadgeCelebration(
      badgeId: 'first_steps',
      titleKey: 'badge_first_steps',
      tier: 'bronze',
    );
  }

  Future<void> signInWithApple() async {
    await authService.signInWithApple();
    signedIn = true;
    await save();
  }

  Future<void> signInDev() async {
    await authService.signInMock();
    signedIn = true;
    await save();
  }

  Future<void> deleteAccount() async {
    await authService.deleteAccount();
    signedIn = false;
    household = null;
    street = null;
    onboardingComplete = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
    notifyListeners();
  }

  Future<void> importHealthFromHealthKit() async {
    final h = household;
    final member = activeMember;
    if (h == null || member == null) return;
    await healthService.requestAuthorization();
    final steps = await healthService.stepsToday();
    final prefs = await SharedPreferences.getInstance();
    if (stepBaseline == 4000 && steps > 0) {
      stepBaseline = (steps * 0.85).round().clamp(2000, 15000);
      await prefs.setInt('step_baseline', stepBaseline);
    }
    final xp = healthService.scoreSteps(todaySteps: steps, baselineSteps: stepBaseline);
    if (xp <= 0) {
      await mockHealthImport();
      return;
    }
    final task = h.tasks.firstWhere(
      (t) =>
          t.assigneeMemberId == member.id &&
          t.confirmation == ConfirmationTier.imported,
      orElse: () => GameTask(
        id: _uuid.v4(),
        titleKey: 'task_steps',
        assigneeMemberId: member.id,
        type: TaskType.autoImported,
        attribute: LifeAttribute.body,
        difficulty: TaskDifficulty.medium,
        estMinutes: 0,
        baseCoins: 10,
        baseXp: 10,
        confirmation: ConfirmationTier.imported,
      ),
    );
    if (!h.tasks.contains(task)) h.tasks.add(task);
    await _verifyTask(task, verifierMemberId: member.id);
    await logPilotEvent('active_day');
  }

  Future<void> mockHealthImport() async {
    final h = household;
    final member = activeMember;
    if (h == null || member == null) return;
    final task = h.tasks.firstWhere(
      (t) =>
          t.assigneeMemberId == member.id &&
          t.confirmation == ConfirmationTier.imported,
      orElse: () => GameTask(
        id: _uuid.v4(),
        titleKey: 'task_steps',
        assigneeMemberId: member.id,
        type: TaskType.autoImported,
        attribute: LifeAttribute.body,
        difficulty: TaskDifficulty.medium,
        estMinutes: 0,
        baseCoins: 10,
        baseXp: 10,
        confirmation: ConfirmationTier.imported,
      ),
    );
    if (!h.tasks.contains(task)) h.tasks.add(task);
    await _verifyTask(task, verifierMemberId: member.id);
  }

  Future<void> uploadPhoto(List<int> bytes, String filename) async {
    final h = household;
    final token = authService.token;
    if (h == null || token == null) return;
    if (h.photoCountThisMonth >= 10) return;
    final client = ApiClient(token: token);
    final file = await client.multipartFromBytes('file', bytes, filename);
    final resp = await client.postMultipart('/media/photos', {
      'household_id': h.id,
      'audience': 'household',
    }, [file]);
    final path = resp['displayUrl'] as String? ?? '/media/photos/${resp['id']}';
    photoWallUrls.add('${ApiConfig.baseUrl}$path');
    h.photoCountThisMonth += 1;
    await save();
  }

  Future<void> uploadStoryAudio(List<int> bytes, {String title = 'Family story'}) async {
    final h = household;
    final elder = h?.members.where((m) => m.role == MemberRole.elder).firstOrNull;
    final token = authService.token;
    if (h == null || elder == null || token == null) return;
    final client = ApiClient(token: token);
    final file = await client.multipartFromBytes('file', bytes, 'story.m4a');
    final resp = await client.postMultipart('/media/stories', {
      'household_id': h.id,
      'elder_member_id': elder.id,
      'title': title,
    }, [file]);
    storyArchive.add(resp);
    await save();
  }

  Future<String?> downloadYearbookPath() async {
    final h = household;
    final token = authService.token;
    if (h == null || token == null) return null;
    final bytes = await ApiClient(token: token).getBytes('/yearbook/${h.id}.pdf');
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/yearbook-${h.id}.pdf');
    await file.writeAsBytes(bytes);
    return file.path;
  }

  Future<void> logPilotEvent(String type, {Map<String, dynamic> payload = const {}}) async {
    final h = household;
    final token = authService.token;
    if (h == null || token == null) return;
    try {
      await PilotService(ApiClient(token: token)).event(
        householdId: h.id,
        type: type,
        payload: payload,
      );
    } catch (_) {}
  }

  Future<void> logConfirmBatch(double seconds) =>
      logPilotEvent('confirm_batch', payload: {'seconds': seconds});

  String? drawRandomCard(String pool) {
    final cards = ContentTables.randomPools[pool];
    if (cards == null || cards.isEmpty) return null;
    final key = '${pool}_${activeMember?.id ?? 'x'}';
    final available = cards.where((c) {
      final cd = '${key}_${c['id']}';
      return !_randomCooldownKeys.contains(cd);
    }).toList();
    if (available.isEmpty) return null;
    final pick = available[Random().nextInt(available.length)];
    _randomCooldownKeys.add('${key}_${pick['id']}');
    return pick['textKey'] as String;
  }

  Future<void> setWishJar(String title, int target, int commit) async {
    final h = household;
    final m = activeMember;
    if (h == null || m == null) return;
    final jar = h.wishJar;
    final add = commit.clamp(0, m.coinsBalance);
    m.coinsBalance -= add;
    jar.title = title;
    jar.targetCoins = target;
    jar.lockedCoins += add;
    await save();
  }

  Future<void> upgradeSoloToHousehold() async {
    final h = household;
    if (h == null || h.playMode != PlayMode.solo) return;
    h.playMode = PlayMode.household;
    h.house.isSoloApartment = false;
    h.house.expansionStage = 'small_house';
    h.house.roomIds = ['living', 'kitchen', 'bedroom'];
    h.treasury = Treasury(balance: 0);
    h.members.add(
      Member(
        id: _uuid.v4(),
        displayName: 'Partner',
        role: MemberRole.adult,
      ),
    );
    await save();
  }

  void clearBadgeCelebration() {
    pendingBadge = null;
    notifyListeners();
  }

  String _randomInvite() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random();
    return List.generate(6, (_) => chars[r.nextInt(chars.length)]).join();
  }

  Future<void> _enrollPilot({required String cohort}) async {
    final h = household;
    final token = authService.token;
    if (h == null || token == null) return;
    try {
      await PilotService(ApiClient(token: token)).enroll(
        householdId: h.id,
        cohort: cohort,
      );
      await logPilotEvent('active_day');
    } catch (_) {}
  }
}