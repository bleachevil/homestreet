import 'package:flutter_test/flutter_test.dart';
import 'package:homelife/domain/economy.dart';
import 'package:homelife/domain/enums.dart';
import 'package:homelife/domain/models.dart';

void main() {
  test('younger child earns higher coin coefficient', () {
    final young = Member(id: '1', displayName: 'Kid', role: MemberRole.child, ageYears: 7);
    final teen = Member(id: '2', displayName: 'Teen', role: MemberRole.child, ageYears: 13);
    final youngCoins = EconomyEngine.priceCoins(
      baseCoins: 10,
      member: young,
      confirmation: ConfirmationTier.parent,
      completionsToday: 0,
    );
    final teenCoins = EconomyEngine.priceCoins(
      baseCoins: 10,
      member: teen,
      confirmation: ConfirmationTier.parent,
      completionsToday: 0,
    );
    expect(youngCoins, greaterThan(teenCoins));
  });

  test('treasury never pays when balance insufficient', () {
    final h = Household(
      id: 'h',
      name: 'Test',
      treasury: Treasury(balance: 0, weeklyBountyBudget: 300),
      members: [
        Member(id: 'c', displayName: 'Child', role: MemberRole.child, ageYears: 8),
      ],
    );
    final task = GameTask(
      id: 't',
      titleKey: 'task_make_bed',
      assigneeMemberId: 'c',
      type: TaskType.childTask,
      attribute: LifeAttribute.body,
      difficulty: TaskDifficulty.easy,
      estMinutes: 5,
      baseCoins: 40,
      baseXp: 4,
      confirmation: ConfirmationTier.parent,
    );
    final result = EconomyEngine.verifyTask(
      household: h,
      task: task,
      assignee: h.members.first,
      dayKey: '2026-01-01',
    );
    expect(result.coinsAwarded, 0);
    expect(result.coinsSkippedReason, 'treasury_low');
    expect(h.treasury.balance, 0);
  });
}