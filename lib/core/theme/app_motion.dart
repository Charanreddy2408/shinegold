import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

/// Motion tokens. Things done many times a day use [quick] or nothing at all.
class AppMotion {
  AppMotion._();

  static const Duration press = Duration(milliseconds: 120);
  static const Duration quick = Duration(milliseconds: 200);
  static const Duration sheet = Duration(milliseconds: 300);

  /// The opening lifts off the first page.
  static const Duration lift = Duration(milliseconds: 520);

  /// The gold pill on its way to another choice.
  static const Duration glide = Duration(milliseconds: 280);

  /// A graph or a big number drawing itself the first time it is seen.
  static const Duration reveal = Duration(milliseconds: 700);

  /// The sheet of a page coming up from the foot of the screen.
  static const Duration arrive = Duration(milliseconds: 640);

  /// A form that was refused shakes its head.
  static const Duration shake = Duration(milliseconds: 280);

  /// One thing melting into another in the same place: a grey shape into its
  /// card, cleared words into the hint.
  static const Duration dissolve = Duration(milliseconds: 400);

  /// The light that cleared words leave behind.
  static const Duration afterglow = Duration(milliseconds: 1000);

  /// How long work may take before a button says so. Anything faster would only
  /// flicker.
  static const Duration patience = Duration(milliseconds: 300);

  /// Something with weight coming to rest, such as a crate on the truck.
  static const Duration land = Duration(milliseconds: 420);

  /// The wait between one part of a page coming in and the next.
  static const Duration stagger = Duration(milliseconds: 40);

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

/// Springs, for what a finger touches or what has weight. They turn round from
/// wherever they are and keep their speed, which a duration cannot.
///
/// The values are those of beUI (MIT, github.com/starc007/ui-components).
abstract final class AppSprings {
  /// A button under a finger.
  static const press =
      SpringDescription(mass: 0.6, stiffness: 500, damping: 30);

  /// Digits, icons and small things that take each other's place.
  static const swap =
      SpringDescription(mass: 0.55, stiffness: 460, damping: 30);

  /// Something that changes its size or its place on the page.
  static const layout =
      SpringDescription(mass: 0.6, stiffness: 360, damping: 32);

  /// The navigation growing into a card: most of the way at once, and then a
  /// soft landing.
  static const unfold = SpringDescription(mass: 1, stiffness: 300, damping: 34);

  /// A card or a sheet with weight. Never swings past its place.
  static const panel =
      SpringDescription(mass: 0.5, stiffness: 420, damping: 40);
}
