import 'api_client.dart';

class PilotService {
  PilotService(this._client);

  final ApiClient _client;

  Future<void> enroll({required String householdId, required String cohort}) async {
    await _client.postJson('/pilot/enroll', {
      'household_id': householdId,
      'cohort': cohort,
    });
  }

  Future<void> event({
    required String householdId,
    required String type,
    Map<String, dynamic> payload = const {},
  }) async {
    await _client.postJson('/pilot/event', {
      'household_id': householdId,
      'event_type': type,
      'payload': payload,
    });
  }
}