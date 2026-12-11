import '../domain/models.dart';
import 'api_client.dart';

class SyncService {
  SyncService(this._client);

  final ApiClient _client;
  int serverRev = 0;

  Future<List<Map<String, dynamic>>> push({
    required Household household,
    Street? street,
    required int clientRev,
  }) async {
    final resp = await _client.postJson('/sync/push', {
      'household_id': household.id,
      'client_rev': clientRev,
      'household': household.toJson(),
      'street': street?.toJson(),
    });
    serverRev = resp['server_rev'] as int? ?? clientRev;
    final badges = (resp['badges'] as List<dynamic>?)?.cast<Map<String, dynamic>>() ?? [];
    return badges;
  }

  Future<({Household? household, Street? street})?> pull(String householdId) async {
    final resp = await _client.getJson('/sync/pull?household_id=$householdId');
    serverRev = resp['server_rev'] as int? ?? 0;
    if (resp['household'] == null) return null;
    return (
      household: Household.fromJson(resp['household'] as Map<String, dynamic>),
      street: resp['street'] != null
          ? Street.fromJson(resp['street'] as Map<String, dynamic>)
          : null,
    );
  }
}