import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/providers/locale_provider.dart';
import '../../shared/widgets/language_picker.dart';
import '../../shared/widgets/sky_tabs.dart';
import 'entry_scene.dart';
import 'farmer_sign_in.dart';
import 'role_picker.dart';
import 'sign_in_body.dart';
import 'staff_sign_in.dart';

/// Farmers and staff sign in here, each in their own way. The phone remembers
/// which one used it last, and starts with the farmer on a new phone.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  /// Null for the moment it takes to read who was here last.
  bool? _isFarmer;
  final _same = SameWords();

  @override
  void initState() {
    super.initState();
    unawaited(_recall());
  }

  Future<void> _recall() async {
    final farmer = await AuthNotifier.loadLastFarmer() != null ||
        await AuthNotifier.loadLastEmployeeId() == null;
    if (mounted) setState(() => _isFarmer ??= farmer);
  }

  Future<void> _enter() async {
    final languageChosen = await LocaleNotifier.isLanguagePromptDone();
    if (!mounted) return;
    context.go(
      languageChosen
          ? AppRoutes.homeFor(ref.read(userRoleProvider))
          : AppRoutes.languageSetup,
    );
  }

  Future<void> _setLanguage(Locale locale) async {
    await ref.read(localeProvider.notifier).setLocale(locale);
    // Chosen here, so there is no need to ask again after signing in.
    await LocaleNotifier.markLanguagePromptDone();
  }

  @override
  Widget build(BuildContext context) {
    return EntryScene(
      below: SkyTabs<Locale>(
        values: supportedAppLocales,
        selected: ref.watch(localeProvider),
        label: LanguageList.nameOf,
        localeOf: (locale) => locale,
        quiet: true,
        onSelected: _setLanguage,
      ),
      people: (height) => RolePicker(
        isFarmer: _isFarmer,
        onChanged: (farmer) => setState(() => _isFarmer = farmer),
        height: height,
      ),
      child: switch (_isFarmer) {
        // The same height while it is not known yet, so nothing moves.
        null || true => FarmerSignIn(same: _same, onSignedIn: _enter),
        false => StaffSignIn(same: _same, onSignedIn: _enter),
      },
    );
  }
}
