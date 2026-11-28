import 'package:flutter/material.dart';

enum RoofType {
  metalSheet(
    name: 'Corrugated / Metal Sheet',
    runoffCoefficient: 0.90,
    icon: Icons.roofing,
    description:
        'Smooth and impermeable surface with highest efficiency (~90%)',
  ),
  concreteTiles(
    name: 'Concrete / Clay Tiles',
    runoffCoefficient: 0.80,
    icon: Icons.home,
    description: 'Common residential roofing with slight absorption (~80%)',
  ),
  asphaltShingles(
    name: 'Asphalt Shingles',
    runoffCoefficient: 0.75,
    icon: Icons.villa,
    description: 'Textured surface with moderate initial retention (~75%)',
  ),
  flatGravel(
    name: 'Flat Gravel / Concrete Slab',
    runoffCoefficient: 0.65,
    icon: Icons.apartment,
    description: 'Flat surfaces with slower drainage and pooling (~65%)',
  ),
  greenRoof(
    name: 'Green / Vegetated Roof',
    runoffCoefficient: 0.50,
    icon: Icons.eco,
    description: 'Soil and vegetation absorb half of the precipitation (~50%)',
  );

  final String name;
  final double runoffCoefficient;
  final IconData icon;
  final String description;

  const RoofType({
    required this.name,
    required this.runoffCoefficient,
    required this.icon,
    required this.description,
  });
}
