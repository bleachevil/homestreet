import 'enums.dart';
import 'models.dart';

class EconomyResult {
  EconomyResult({
    required this.xpAwarded,
    required this.coinsAwarded,
    this.paidFromTreasury = false,
    this.treasuryContribution = 0,
    this.coinsSkippedReason,
  });

  final int xpAwarded;
  final int coinsAwarded;
  final bool paidFromTreasury;
  final int treasuryContribution;
  final String? coinsSkippedReason;
}

class EconomyEngine {
  static double evidenceMultiplier(ConfirmationTier c) => switch (c) {
        ConfirmationTier.selfReport => 0.3,
        _ => 1.0,
      };

  static int priceCoins({
    required int baseCoins,
    required Member member,
    required ConfirmationTier confirmation,
    required int completionsToday,
  }) {
    if (baseCoins <= 0) return 0;
    var coins = (baseCoins *
            evidenceMultiplier(confirmation) *
            member.ageCoinCoefficient())
        .round();
    if (completionsToday == 1) {
      coins = (coins * 0.5).round();
    } else if (completionsToday >= 2) {
      return 0;
    }
    return coins.clamp(0, 999999);
  }

  static int applySelfGrowthCap(Member member, int requestedCoins, String dayKey) {
    if (member.lastSelfGrowthDay != dayKey) {
      member.selfGrowthCoinsToday = 0;
      member.lastSelfGrowthDay = dayKey;
    }
    final remaining = 20 - member.selfGrowthCoinsToday;
    if (remaining <= 0) return 0;
    final granted = requestedCoins.clamp(0, remaining);
    member.selfGrowthCoinsToday += granted;
    return granted;
  }

  static EconomyResult verifyTask({
    required Household household,
    required GameTask task,
    required Member assignee,
    required String dayKey,
    String? verifierMemberId,
  }) {
    final xp = task.baseXp;
    assignee.attributes.addXp(task.attribute, xp);
    assignee.xp += xp;
    assignee.level = 1 + (assignee.attributes.totalLevel ~/ 10);

    final coinsRequested = priceCoins(
      baseCoins: task.baseCoins,
      member: assignee,
      confirmation: task.confirmation,
      completionsToday: task.completionsToday,
    );

    if (coinsRequested == 0 && task.completionsToday >= 2) {
      return EconomyResult(
        xpAwarded: xp,
        coinsAwarded: 0,
        coinsSkippedReason: 'repeat_xp_only',
      );
    }

    final isTreasuryTask = household.playMode == PlayMode.household &&
        (task.type == TaskType.childTask ||
            task.type == TaskType.assigned &&
                task.confirmation != ConfirmationTier.selfReport &&
                task.confirmation != ConfirmationTier.imported);

    if (assignee.role == MemberRole.elder && household.playMode == PlayMode.household) {
      household.treasury.balance += coinsRequested;
      return EconomyResult(
        xpAwarded: xp,
        coinsAwarded: coinsRequested,
        paidFromTreasury: false,
      );
    }

    if (!isTreasuryTask) {
      var coins = coinsRequested;
      if (task.confirmation == ConfirmationTier.selfReport) {
        coins = applySelfGrowthCap(assignee, coins, dayKey);
      }
      assignee.coinsBalance += coins;

      if (household.playMode == PlayMode.household &&
          assignee.role == MemberRole.adult &&
          task.confirmation == ConfirmationTier.assigner &&
          verifierMemberId != null) {
        final pct = household.treasury.autoContributionPct;
        final contribution = (coins * pct / 100).round();
        if (assignee.coinsBalance >= contribution) {
          assignee.coinsBalance -= contribution;
          household.treasury.balance += contribution;
        }
      }
      return EconomyResult(xpAwarded: xp, coinsAwarded: coins);
    }

    if (household.treasury.bountySpentThisWeek >=
        household.treasury.weeklyBountyBudget) {
      return EconomyResult(
        xpAwarded: xp,
        coinsAwarded: 0,
        coinsSkippedReason: 'weekly_bounty_cap',
      );
    }

    if (household.treasury.balance < coinsRequested) {
      return EconomyResult(
        xpAwarded: xp,
        coinsAwarded: 0,
        coinsSkippedReason: 'treasury_low',
      );
    }

    household.treasury.balance -= coinsRequested;
    household.treasury.bountySpentThisWeek += coinsRequested;
    assignee.coinsBalance += coinsRequested;

    return EconomyResult(
      xpAwarded: xp,
      coinsAwarded: coinsRequested,
      paidFromTreasury: true,
    );
  }

  static void redeemFamilyReward(Household household, Member member, RewardItem reward) {
    if (member.coinsBalance < reward.costCoins) return;
    member.coinsBalance -= reward.costCoins;
    household.treasury.balance += reward.costCoins;
  }

  static bool purchaseGameShop(Member payer, int price) {
    if (payer.coinsBalance < price) return false;
    payer.coinsBalance -= price;
    return true;
  }

  static int sundaySettlementCost(Household household) {
    if (household.playMode == PlayMode.solo) return 30;
    return 50;
  }

  static void runWeeklyTreasuryGrant(Household household) {
    household.treasury.balance += household.treasury.weeklyBaseGrant;
    household.treasury.bountySpentThisWeek = 0;
  }
}