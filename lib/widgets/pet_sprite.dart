import 'package:flutter/material.dart';

import '../domain/enums.dart';

class PetSprite extends StatelessWidget {
  const PetSprite({super.key, required this.species, this.height = 120});

  final PetSpecies species;
  final double height;

  static String assetFor(PetSpecies species) {
    return switch (species) {
      PetSpecies.cat => 'assets/pets/stills/pet-cat-sitting.webp',
      PetSpecies.shiba => 'assets/pets/stills/pet-shiba-sitting.webp',
      PetSpecies.rabbit => 'assets/pets/stills/pet-bunny-sitting.webp',
      PetSpecies.redPanda => 'assets/pets/stills/pet-redpanda-sitting.webp',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      assetFor(species),
      height: height,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => Icon(Icons.pets, size: height * 0.6),
    );
  }
}