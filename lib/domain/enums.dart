enum MemberRole { adult, child, elder }

enum UIMode { parent, child, teen, elder }

enum PlayMode { solo, household }

enum LifeAttribute { body, mind, career, wealth, social, mood }

enum TaskDifficulty { micro, easy, medium, hard, epic }

enum TaskType { autoImported, assigned, childTask }

enum TaskStatus { scheduled, pending, verified, flagged, expired }

enum ConfirmationTier { parent, assigner, imported, selfReport }

enum StreetType { family, friends }

enum PetSpecies { cat, shiba, rabbit, redPanda }

enum PhotoAudience { household, namedHouseholds, street }

enum WalletParty { system, treasury, member, burned }

enum WalletReason {
  task,
  selfGrowth,
  rewardRecycle,
  gameShop,
  project,
  weeklySettlement,
  treasuryGrant,
}