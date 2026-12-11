import 'package:health/health.dart';

class HealthService {
  HealthService() : _health = Health();

  final Health _health;
  bool _authorized = false;

  static const _types = [
    HealthDataType.STEPS,
    HealthDataType.SLEEP_ASLEEP,
    HealthDataType.WORKOUT,
  ];

  Future<bool> requestAuthorization() async {
    _authorized = await _health.requestAuthorization(
      _types,
      permissions: List.filled(_types.length, HealthDataAccess.READ),
    );
    return _authorized;
  }

  Future<int> stepsToday() async {
    if (!_authorized) return 0;
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final data = await _health.getHealthDataFromTypes(
      types: [HealthDataType.STEPS],
      startTime: start,
      endTime: now,
    );
    var total = 0.0;
    for (final p in data) {
      if (p.value is NumericHealthValue) {
        total += (p.value as NumericHealthValue).numericValue;
      }
    }
    return total.clamp(0, 25000).toInt();
  }

  /// Brief §8.3: score improvement vs personal baseline stored locally.
  int scoreSteps({required int todaySteps, required int baselineSteps}) {
    if (todaySteps <= baselineSteps) return 0;
    final improvement = (todaySteps - baselineSteps) / (baselineSteps == 0 ? 4000 : baselineSteps);
    if (improvement >= 0.5) return 15;
    if (improvement >= 0.25) return 10;
    if (improvement > 0) return 5;
    return 0;
  }
}