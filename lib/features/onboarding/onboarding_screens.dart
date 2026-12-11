import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/app_brand.dart';
import '../../domain/enums.dart';
import '../../l10n/app_strings.dart';
import '../../state/app_state.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 40),
              Text(
                AppBrand.displayName,
                style: Theme.of(context).textTheme.headlineLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                S.tr('welcome_subtitle'),
                textAlign: TextAlign.center,
              ),
              const Spacer(),
              FilledButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const OnboardingScreen(solo: true),
                  ),
                ),
                child: Text(S.tr('btn_solo')),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const OnboardingScreen(solo: false),
                  ),
                ),
                child: Text(S.tr('btn_household')),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () async {
                  await state.loadDemoHousehold();
                  if (context.mounted) {
                    Navigator.pushReplacementNamed(context, '/home');
                  }
                },
                child: Text(S.tr('btn_demo')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.solo});

  final bool solo;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int adults = 2;
  final childAges = <int>[8];
  final goals = <String>{
    'goal_fitness',
    'goal_housework',
  };
  PetSpecies pet = PetSpecies.cat;
  bool childConsent = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.tr('onboarding_title'))),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          if (!widget.solo) ...[
            Text(S.tr('onboarding_adults')),
            Row(
              children: [
                IconButton(
                  onPressed: adults > 1 ? () => setState(() => adults--) : null,
                  icon: const Icon(Icons.remove),
                ),
                Text('$adults'),
                IconButton(
                  onPressed: adults < 2 ? () => setState(() => adults++) : null,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            Text(S.tr('onboarding_children')),
            Wrap(
              spacing: 8,
              children: [
                for (final age in childAges)
                  Chip(
                    label: Text('$age'),
                    onDeleted: childAges.length > 1
                        ? () => setState(() => childAges.remove(age))
                        : null,
                  ),
                ActionChip(
                  label: const Text('+ child'),
                  onPressed: () => setState(() => childAges.add(6)),
                ),
              ],
            ),
            CheckboxListTile(
              value: childConsent,
              onChanged: (v) => setState(() => childConsent = v ?? false),
              title: Text(S.tr('child_consent')),
            ),
          ],
          Text(S.tr('onboarding_goals')),
          Wrap(
            spacing: 8,
            children: [
              for (final key in [
                'goal_fitness',
                'goal_housework',
                'goal_study',
                'goal_saving',
              ])
                FilterChip(
                  label: Text(S.tr(key)),
                  selected: goals.contains(key),
                  onSelected: (on) => setState(() {
                    if (on) {
                      goals.add(key);
                    } else {
                      goals.remove(key);
                    }
                  }),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(S.tr('pet_pick')),
          const SizedBox(height: 8),
          SegmentedButton<PetSpecies>(
            segments: [
              ButtonSegment(value: PetSpecies.cat, label: Text(S.tr('pet_cat'))),
              ButtonSegment(value: PetSpecies.shiba, label: Text(S.tr('pet_shiba'))),
              ButtonSegment(value: PetSpecies.rabbit, label: Text(S.tr('pet_rabbit'))),
              ButtonSegment(
                value: PetSpecies.redPanda,
                label: Text(S.tr('pet_red_panda')),
              ),
            ],
            selected: {pet},
            onSelectionChanged: (s) => setState(() => pet = s.first),
          ),
          const SizedBox(height: 32),
          FilledButton(
            onPressed: () async {
              final state = context.read<AppState>();
              if (widget.solo) {
                await state.startSolo(goalKeys: goals.toList(), pet: pet);
              } else {
                if (!childConsent && childAges.isNotEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(S.tr('child_consent'))),
                  );
                  return;
                }
                await state.startHousehold(
                  adultCount: adults,
                  childAges: childAges,
                  goalKeys: goals.toList(),
                  pet: pet,
                  childConsent: childConsent,
                );
              }
              if (context.mounted) {
                Navigator.pushReplacementNamed(context, '/home');
              }
            },
            child: Text(S.tr('btn_continue')),
          ),
        ],
      ),
    );
  }
}