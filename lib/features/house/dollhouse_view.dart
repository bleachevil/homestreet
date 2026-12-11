import 'package:flutter/material.dart';

import '../../domain/models.dart';
import '../../l10n/app_strings.dart';

/// Side-view cross-section dollhouse placeholder (2D art ships in content packs).
class DollhouseView extends StatelessWidget {
  const DollhouseView({super.key, required this.house});

  final HouseState house;

  @override
  Widget build(BuildContext context) {
    final rooms = house.isSoloApartment
        ? [
            _RoomTile(
              label: S.tr('dollhouse_living'),
              color: const Color(0xFFE8C4A0),
            ),
          ]
        : [
            _RoomTile(label: S.tr('dollhouse_living'), color: const Color(0xFFE8C4A0)),
            _RoomTile(label: S.tr('dollhouse_kitchen'), color: const Color(0xFFD4E8C4)),
            _RoomTile(label: S.tr('dollhouse_bedroom'), color: const Color(0xFFC4D4E8)),
            _RoomTile(label: S.tr('dollhouse_pet'), color: const Color(0xFFF0E0C8)),
          ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              S.tr('house_cozy_cottage'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 160,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final room in rooms)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: room,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text('Level ${house.level} · ${house.expansionStage}'),
          ],
        ),
      ),
    );
  }
}

class _RoomTile extends StatelessWidget {
  const _RoomTile({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Expanded(
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: color,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
              border: Border.all(color: const Color(0xFF8B7355)),
            ),
            child: Center(
              child: Icon(
                Icons.weekend_outlined,
                color: Colors.brown.shade700.withValues(alpha: 0.5),
                size: 32,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11)),
      ],
    );
  }
}