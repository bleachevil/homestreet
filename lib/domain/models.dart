import 'enums.dart';

class MemberAttributes {
  MemberAttributes({
    this.body = 0,
    this.mind = 0,
    this.career = 0,
    this.wealth = 0,
    this.social = 0,
    this.mood = 0,
  });

  int body;
  int mind;
  int career;
  int wealth;
  int social;
  int mood;

  int get totalLevel => body + mind + career + wealth + social + mood;

  int levelFor(LifeAttribute attr) => switch (attr) {
        LifeAttribute.body => body,
        LifeAttribute.mind => mind,
        LifeAttribute.career => career,
        LifeAttribute.wealth => wealth,
        LifeAttribute.social => social,
        LifeAttribute.mood => mood,
      };

  void addXp(LifeAttribute attr, int xp) {
    switch (attr) {
      case LifeAttribute.body:
        body += xp;
      case LifeAttribute.mind:
        mind += xp;
      case LifeAttribute.career:
        career += xp;
      case LifeAttribute.wealth:
        wealth += xp;
      case LifeAttribute.social:
        social += xp;
      case LifeAttribute.mood:
        mood += xp;
    }
  }

  Map<String, dynamic> toJson() => {
        'body': body,
        'mind': mind,
        'career': career,
        'wealth': wealth,
        'social': social,
        'mood': mood,
      };

  factory MemberAttributes.fromJson(Map<String, dynamic> j) =>
      MemberAttributes(
        body: j['body'] as int? ?? 0,
        mind: j['mind'] as int? ?? 0,
        career: j['career'] as int? ?? 0,
        wealth: j['wealth'] as int? ?? 0,
        social: j['social'] as int? ?? 0,
        mood: j['mood'] as int? ?? 0,
      );
}

class Member {
  Member({
    required this.id,
    required this.displayName,
    required this.role,
    this.ageYears = 30,
    this.isTeenSkin = false,
    MemberAttributes? attributes,
    this.xp = 0,
    this.level = 1,
    this.coinsBalance = 0,
    this.occupationKey = 'occupation_office',
    this.hobbyKeys = const [],
    this.hiddenSkillRevealed = false,
    this.earnedBadgeIds = const [],
    this.selfGrowthCoinsToday = 0,
    this.lastSelfGrowthDay = '',
  }) : attributes = attributes ?? MemberAttributes();

  final String id;
  String displayName;
  MemberRole role;
  int ageYears;
  bool isTeenSkin;
  late MemberAttributes attributes;
  int xp;
  int level;
  int coinsBalance;
  String occupationKey;
  List<String> hobbyKeys;
  bool hiddenSkillRevealed;
  List<String> earnedBadgeIds;
  int selfGrowthCoinsToday;
  String lastSelfGrowthDay;

  bool get isChild => role == MemberRole.child;
  bool get isElder => role == MemberRole.elder;

  double ageCoinCoefficient() {
    if (role == MemberRole.child) {
      if (ageYears <= 8) return 1.5;
      if (ageYears <= 12) return 1.2;
    }
    return 1.0;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'displayName': displayName,
        'role': role.name,
        'ageYears': ageYears,
        'isTeenSkin': isTeenSkin,
        'attributes': attributes.toJson(),
        'xp': xp,
        'level': level,
        'coinsBalance': coinsBalance,
        'occupationKey': occupationKey,
        'hobbyKeys': hobbyKeys,
        'hiddenSkillRevealed': hiddenSkillRevealed,
        'earnedBadgeIds': earnedBadgeIds,
        'selfGrowthCoinsToday': selfGrowthCoinsToday,
        'lastSelfGrowthDay': lastSelfGrowthDay,
      };

  factory Member.fromJson(Map<String, dynamic> j) => Member(
        id: j['id'] as String,
        displayName: j['displayName'] as String,
        role: MemberRole.values.byName(j['role'] as String),
        ageYears: j['ageYears'] as int? ?? 30,
        isTeenSkin: j['isTeenSkin'] as bool? ?? false,
        attributes: MemberAttributes.fromJson(
              j['attributes'] as Map<String, dynamic>? ?? {},
            ),
        xp: j['xp'] as int? ?? 0,
        level: j['level'] as int? ?? 1,
        coinsBalance: j['coinsBalance'] as int? ?? 0,
        occupationKey: j['occupationKey'] as String? ?? 'occupation_office',
        hobbyKeys:
            (j['hobbyKeys'] as List<dynamic>?)?.cast<String>() ?? const [],
        hiddenSkillRevealed: j['hiddenSkillRevealed'] as bool? ?? false,
        earnedBadgeIds:
            (j['earnedBadgeIds'] as List<dynamic>?)?.cast<String>() ?? const [],
        selfGrowthCoinsToday: j['selfGrowthCoinsToday'] as int? ?? 0,
        lastSelfGrowthDay: j['lastSelfGrowthDay'] as String? ?? '',
      );
}

class Treasury {
  Treasury({
    this.balance = 100,
    this.weeklyBaseGrant = 100,
    this.autoContributionPct = 40,
    this.weeklyBountyBudget = 300,
    this.bountySpentThisWeek = 0,
  });

  int balance;
  int weeklyBaseGrant;
  int autoContributionPct;
  int weeklyBountyBudget;
  int bountySpentThisWeek;

  Map<String, dynamic> toJson() => {
        'balance': balance,
        'weeklyBaseGrant': weeklyBaseGrant,
        'autoContributionPct': autoContributionPct,
        'weeklyBountyBudget': weeklyBountyBudget,
        'bountySpentThisWeek': bountySpentThisWeek,
      };

  factory Treasury.fromJson(Map<String, dynamic> j) => Treasury(
        balance: j['balance'] as int? ?? 100,
        weeklyBaseGrant: j['weeklyBaseGrant'] as int? ?? 100,
        autoContributionPct: j['autoContributionPct'] as int? ?? 40,
        weeklyBountyBudget: j['weeklyBountyBudget'] as int? ?? 300,
        bountySpentThisWeek: j['bountySpentThisWeek'] as int? ?? 0,
      );
}

class GameTask {
  GameTask({
    required this.id,
    required this.titleKey,
    required this.assigneeMemberId,
    this.assignerMemberId,
    required this.type,
    required this.attribute,
    required this.difficulty,
    required this.estMinutes,
    required this.baseCoins,
    required this.baseXp,
    required this.confirmation,
    this.status = TaskStatus.scheduled,
    this.manualConfirmRequired = false,
    this.createdAt,
    this.completionsToday = 0,
  });

  final String id;
  final String titleKey;
  String assigneeMemberId;
  String? assignerMemberId;
  TaskType type;
  LifeAttribute attribute;
  TaskDifficulty difficulty;
  int estMinutes;
  int baseCoins;
  int baseXp;
  ConfirmationTier confirmation;
  TaskStatus status;
  bool manualConfirmRequired;
  DateTime? createdAt;
  int completionsToday;

  Map<String, dynamic> toJson() => {
        'id': id,
        'titleKey': titleKey,
        'assigneeMemberId': assigneeMemberId,
        'assignerMemberId': assignerMemberId,
        'type': type.name,
        'attribute': attribute.name,
        'difficulty': difficulty.name,
        'estMinutes': estMinutes,
        'baseCoins': baseCoins,
        'baseXp': baseXp,
        'confirmation': confirmation.name,
        'status': status.name,
        'manualConfirmRequired': manualConfirmRequired,
        'createdAt': createdAt?.toIso8601String(),
        'completionsToday': completionsToday,
      };

  factory GameTask.fromJson(Map<String, dynamic> j) => GameTask(
        id: j['id'] as String,
        titleKey: j['titleKey'] as String,
        assigneeMemberId: j['assigneeMemberId'] as String,
        assignerMemberId: j['assignerMemberId'] as String?,
        type: TaskType.values.byName(j['type'] as String),
        attribute: LifeAttribute.values.byName(j['attribute'] as String),
        difficulty: TaskDifficulty.values.byName(j['difficulty'] as String),
        estMinutes: j['estMinutes'] as int? ?? 0,
        baseCoins: j['baseCoins'] as int? ?? 0,
        baseXp: j['baseXp'] as int? ?? 0,
        confirmation:
            ConfirmationTier.values.byName(j['confirmation'] as String),
        status: TaskStatus.values.byName(j['status'] as String? ?? 'scheduled'),
        manualConfirmRequired: j['manualConfirmRequired'] as bool? ?? false,
        createdAt: j['createdAt'] != null
            ? DateTime.parse(j['createdAt'] as String)
            : null,
        completionsToday: j['completionsToday'] as int? ?? 0,
      );
}

class RewardItem {
  RewardItem({
    required this.id,
    required this.titleKey,
    required this.costCoins,
    this.active = true,
  });

  final String id;
  String titleKey;
  int costCoins;
  bool active;

  Map<String, dynamic> toJson() => {
        'id': id,
        'titleKey': titleKey,
        'costCoins': costCoins,
        'active': active,
      };

  factory RewardItem.fromJson(Map<String, dynamic> j) => RewardItem(
        id: j['id'] as String,
        titleKey: j['titleKey'] as String,
        costCoins: j['costCoins'] as int,
        active: j['active'] as bool? ?? true,
      );
}

class HouseState {
  HouseState({
    this.level = 1,
    this.expansionStage = 'starter',
    this.roomIds = const ['living', 'kitchen'],
    this.isSoloApartment = false,
    this.exteriorStyleKey = 'house_cozy_cottage',
  });

  int level;
  String expansionStage;
  List<String> roomIds;
  bool isSoloApartment;
  String exteriorStyleKey;

  Map<String, dynamic> toJson() => {
        'level': level,
        'expansionStage': expansionStage,
        'roomIds': roomIds,
        'isSoloApartment': isSoloApartment,
        'exteriorStyleKey': exteriorStyleKey,
      };

  factory HouseState.fromJson(Map<String, dynamic> j) => HouseState(
        level: j['level'] as int? ?? 1,
        expansionStage: j['expansionStage'] as String? ?? 'starter',
        roomIds:
            (j['roomIds'] as List<dynamic>?)?.cast<String>() ?? ['living'],
        isSoloApartment: j['isSoloApartment'] as bool? ?? false,
        exteriorStyleKey:
            j['exteriorStyleKey'] as String? ?? 'house_cozy_cottage',
      );
}

class PetState {
  PetState({
    required this.species,
    this.name = '',
    this.mood = 'happy',
  });

  PetSpecies species;
  String name;
  String mood;

  Map<String, dynamic> toJson() => {
        'species': species.name,
        'name': name,
        'mood': mood,
      };

  factory PetState.fromJson(Map<String, dynamic> j) => PetState(
        species: PetSpecies.values.byName(j['species'] as String),
        name: j['name'] as String? ?? '',
        mood: j['mood'] as String? ?? 'happy',
      );
}

class WishJar {
  WishJar({this.title = '', this.targetCoins = 0, this.lockedCoins = 0});

  String title;
  int targetCoins;
  int lockedCoins;

  Map<String, dynamic> toJson() => {
        'title': title,
        'targetCoins': targetCoins,
        'lockedCoins': lockedCoins,
      };

  factory WishJar.fromJson(Map<String, dynamic> j) => WishJar(
        title: j['title'] as String? ?? '',
        targetCoins: j['targetCoins'] as int? ?? 0,
        lockedCoins: j['lockedCoins'] as int? ?? 0,
      );
}

class StreetProject {
  StreetProject({
    required this.id,
    required this.titleKey,
    this.targetProgress = 100,
    this.currentProgress = 0,
  });

  final String id;
  String titleKey;
  int targetProgress;
  int currentProgress;

  Map<String, dynamic> toJson() => {
        'id': id,
        'titleKey': titleKey,
        'targetProgress': targetProgress,
        'currentProgress': currentProgress,
      };

  factory StreetProject.fromJson(Map<String, dynamic> j) => StreetProject(
        id: j['id'] as String,
        titleKey: j['titleKey'] as String,
        targetProgress: j['targetProgress'] as int? ?? 100,
        currentProgress: j['currentProgress'] as int? ?? 0,
      );
}

class Street {
  Street({
    required this.id,
    required this.name,
    required this.inviteCode,
    this.streetType = StreetType.family,
    this.householdIds = const [],
    this.project,
  });

  final String id;
  String name;
  String inviteCode;
  StreetType streetType;
  List<String> householdIds;
  StreetProject? project;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'inviteCode': inviteCode,
        'streetType': streetType.name,
        'householdIds': householdIds,
        'project': project?.toJson(),
      };

  factory Street.fromJson(Map<String, dynamic> j) => Street(
        id: j['id'] as String,
        name: j['name'] as String,
        inviteCode: j['inviteCode'] as String,
        streetType:
            StreetType.values.byName(j['streetType'] as String? ?? 'family'),
        householdIds:
            (j['householdIds'] as List<dynamic>?)?.cast<String>() ?? const [],
        project: j['project'] != null
            ? StreetProject.fromJson(j['project'] as Map<String, dynamic>)
            : null,
      );
}

class Household {
  Household({
    required this.id,
    required this.name,
    this.streetId,
    this.members = const [],
    Treasury? treasury,
    List<GameTask>? tasks,
    List<RewardItem>? rewards,
    HouseState? house,
    this.pet,
    this.playMode = PlayMode.household,
    this.autoConfirmHour = 21,
    this.chapterGoalKey = '',
    this.hiddenTraitRevealed = false,
    this.coupleSynergyRevealed = false,
    this.photoCountThisMonth = 0,
    this.childConsentRecorded = false,
  })  : treasury = treasury ?? Treasury(),
        tasks = tasks ?? [],
        rewards = rewards ?? [],
        house = house ?? HouseState();

  final String id;
  String name;
  String? streetId;
  List<Member> members;
  Treasury treasury;
  List<GameTask> tasks;
  List<RewardItem> rewards;
  HouseState house;
  PetState? pet;
  PlayMode playMode;
  int autoConfirmHour;
  String chapterGoalKey;
  bool hiddenTraitRevealed;
  bool coupleSynergyRevealed;
  int photoCountThisMonth;
  bool childConsentRecorded;

  WishJar wishJar = WishJar();

  Member? memberById(String id) {
    try {
      return members.firstWhere((m) => m.id == id);
    } catch (_) {
      return null;
    }
  }

  List<Member> get adults =>
      members.where((m) => m.role == MemberRole.adult).toList();

  List<Member> get children =>
      members.where((m) => m.role == MemberRole.child).toList();

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'streetId': streetId,
        'members': members.map((m) => m.toJson()).toList(),
        'treasury': treasury.toJson(),
        'tasks': tasks.map((t) => t.toJson()).toList(),
        'rewards': rewards.map((r) => r.toJson()).toList(),
        'house': house.toJson(),
        'pet': pet?.toJson(),
        'playMode': playMode.name,
        'autoConfirmHour': autoConfirmHour,
        'chapterGoalKey': chapterGoalKey,
        'wishJar': wishJar.toJson(),
        'hiddenTraitRevealed': hiddenTraitRevealed,
        'coupleSynergyRevealed': coupleSynergyRevealed,
        'photoCountThisMonth': photoCountThisMonth,
        'childConsentRecorded': childConsentRecorded,
      };

  factory Household.fromJson(Map<String, dynamic> j) {
    final h = Household(
      id: j['id'] as String,
      name: j['name'] as String,
      streetId: j['streetId'] as String?,
      members: (j['members'] as List<dynamic>?)
              ?.map((e) => Member.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      treasury: Treasury.fromJson(
        j['treasury'] as Map<String, dynamic>? ?? {},
      ),
      tasks: (j['tasks'] as List<dynamic>?)
              ?.map((e) => GameTask.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      rewards: (j['rewards'] as List<dynamic>?)
              ?.map((e) => RewardItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      house: HouseState.fromJson(j['house'] as Map<String, dynamic>? ?? {}),
      pet: j['pet'] != null
          ? PetState.fromJson(j['pet'] as Map<String, dynamic>)
          : null,
      playMode:
          PlayMode.values.byName(j['playMode'] as String? ?? 'household'),
      autoConfirmHour: j['autoConfirmHour'] as int? ?? 21,
      chapterGoalKey: j['chapterGoalKey'] as String? ?? '',
      hiddenTraitRevealed: j['hiddenTraitRevealed'] as bool? ?? false,
      coupleSynergyRevealed: j['coupleSynergyRevealed'] as bool? ?? false,
      photoCountThisMonth: j['photoCountThisMonth'] as int? ?? 0,
      childConsentRecorded: j['childConsentRecorded'] as bool? ?? false,
    );
    h.wishJar = WishJar.fromJson(j['wishJar'] as Map<String, dynamic>? ?? {});
    return h;
  }
}

/// Earned badge surfaced to UI only at earn time — no catalogue payload.
class BadgeCelebration {
  BadgeCelebration({
    required this.badgeId,
    required this.titleKey,
    required this.tier,
  });

  final String badgeId;
  final String titleKey;
  final String tier;
}