import 'package:flutter/material.dart';

/// Motion tokens. Things done many times a day use [quick] or nothing at all.
class AppMotion {
  AppMotion._();

  static const Duration press = Duration(milliseconds: 120);
  static const Duration quick = Duration(milliseconds: 200);
  static const Duration sheet = Duration(milliseconds: 300);

  /// The gold pill on its way to another choice.
  static const Duration glide = Duration(milliseconds: 280);

  /// A graph or a big number drawing itself the first time it is seen.
  static const Duration reveal = Duration(milliseconds: 700);

  /// A form that was refused shakes its head.
  static const Duration shake = Duration(milliseconds: 320);

  /// Something with weight coming to rest, such as a crate on the truck.
  static const Duration land = Duration(milliseconds: 420);

  /// Exits are shorter than entrances.
  static const Duration exit = Duration(milliseconds: 150);

  static const Curve easeOut = Cubic(0.23, 1, 0.32, 1);
  static const Curve easeInOut = Cubic(0.77, 0, 0.175, 1);
  static const Curve drawer = Cubic(0.32, 0.72, 0, 1);

  static const double pressScale = 0.96;

  /// True when the phone asks for less movement. Fades may stay; anything that
  /// moves, scales or loops must stop.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;
}
