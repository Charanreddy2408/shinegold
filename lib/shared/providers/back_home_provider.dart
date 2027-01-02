import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Goes up each time the back button brings somebody to their first page. The
/// lists in the other tabs are whole again after it: no filter and no search
/// that was forgotten there.
final backHomeProvider = StateProvider<int>((ref) => 0);

/// The form in the executive's Onboard tab uses the back button itself, to go
/// one step back.
final onboardUsesBackProvider = StateProvider.autoDispose<bool>((ref) => false);
